import { Response, NextFunction } from 'express';
import { AuthRequest } from '../middlewares/auth.middleware';
import { getWalletSummary, requestDeposit, requestWithdrawal } from '../services/wallet.service';
import { persistUploadedFile } from '../services/storage.service';

export async function getWalletController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const data = await getWalletSummary(req.user!.id);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

export async function depositController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    let proofImageUrl: string | undefined;
    if (req.file) {
      proofImageUrl = await persistUploadedFile(req.file.path, 'avatars', req.file.filename);
    }

    const tx = await requestDeposit({
      userId: req.user!.id,
      method: req.body.method,
      amount: parseFloat(req.body.amount),
      externalRef: req.body.externalRef,
      proofImageUrl,
    });

    res.status(201).json({ success: true, data: tx });
  } catch (err) {
    next(err);
  }
}

export async function withdrawController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const tx = await requestWithdrawal({
      userId: req.user!.id,
      method: req.body.method,
      amount: parseFloat(req.body.amount),
      targetPhone: req.body.targetPhone,
    });

    res.status(201).json({ success: true, data: tx });
  } catch (err) {
    next(err);
  }
}