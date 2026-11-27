import { Response, NextFunction } from 'express';
import { AuthRequest } from '../middlewares/auth.middleware';
import { getUserNotifications, markAllNotificationsRead } from '../services/notification.service';

export async function listNotificationsController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const list = await getUserNotifications(req.user!.id);
    res.json({ success: true, data: list });
  } catch (err) {
    next(err);
  }
}

export async function markNotificationsReadController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    await markAllNotificationsRead(req.user!.id);
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
}