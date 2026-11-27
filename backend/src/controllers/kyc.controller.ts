import { Response, NextFunction } from 'express';
import { AuthRequest } from '../middlewares/auth.middleware';
import { AppError } from '../middlewares/error.middleware';
import { submitKyc } from '../services/kyc.service';
import { persistUploadedFile } from '../services/storage.service';
import { prisma } from '../config/database';

export async function submitKycController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const files = req.files as { [fieldname: string]: Express.Multer.File[] } | undefined;
    const idFrontFile = files?.idFront?.[0];
    const selfieFile = files?.selfie?.[0];

    if (!idFrontFile || !selfieFile) {
      throw new AppError('Ou dwe telechaje foto pyès idantite w ak selfie a');
    }

    const idFrontUrl = await persistUploadedFile(idFrontFile.path, 'kyc', idFrontFile.filename);
    const selfieUrl = await persistUploadedFile(selfieFile.path, 'kyc', selfieFile.filename);

    const submission = await submitKyc({
      userId: req.user!.id,
      documentType: req.body.documentType || 'CIN',
      documentNumber: req.body.documentNumber || '',
      idFrontUrl,
      selfieUrl,
    });

    res.status(201).json({ success: true, data: submission });
  } catch (err) {
    next(err);
  }
}

export async function getMyKycStatusController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const latest = await prisma.kycSubmission.findFirst({
      where: { userId: req.user!.id },
      orderBy: { createdAt: 'desc' },
    });
    res.json({ success: true, data: latest });
  } catch (err) {
    next(err);
  }
}