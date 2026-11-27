import { Response, NextFunction } from 'express';
import { AuthRequest } from '../middlewares/auth.middleware';
import { AppError } from '../middlewares/error.middleware';
import { createSupportMessage, getUserSupportMessages } from '../services/support.service';
import { persistUploadedFile } from '../services/storage.service';

export async function getMySupportMessagesController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const messages = await getUserSupportMessages(req.user!.id);
    res.json({ success: true, data: messages });
  } catch (err) {
    next(err);
  }
}

export async function sendSupportMessageController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const msg = await createSupportMessage({
      senderId: req.user!.id,
      roomUserId: req.user!.id,
      content: req.body.content,
      isFromAdmin: false,
    });
    res.status(201).json({ success: true, data: msg });
  } catch (err) {
    next(err);
  }
}

export async function sendSupportAttachmentController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    if (!req.file) {
      throw new AppError('Tanpri chwazi yon fichye oswa foto prèv', 400);
    }
    const fileUrl = await persistUploadedFile(req.file.path, 'support', req.file.filename);
    const caption = String(req.body?.content || '').trim();
    const content = caption.length > 0 ? `[FILE:${fileUrl}]\n${caption}` : `[FILE:${fileUrl}]`;
    const msg = await createSupportMessage({
      senderId: req.user!.id,
      roomUserId: req.user!.id,
      content,
      isFromAdmin: false,
    });
    res.status(201).json({ success: true, data: msg });
  } catch (err) {
    next(err);
  }
}