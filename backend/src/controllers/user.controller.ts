import { Response, NextFunction } from 'express';
import { AuthRequest } from '../middlewares/auth.middleware';
import { changeUserPin, deleteUserAccount, getMyProfile, updateUserPreferences } from '../services/user.service';
import { persistUploadedFile } from '../services/storage.service';

export async function getProfileController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const profile = await getMyProfile(req.user!.id);
    res.json({ success: true, data: profile });
  } catch (err) {
    next(err);
  }
}

export async function updateProfileController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    let avatarUrl: string | undefined;
    if (req.file) {
      avatarUrl = await persistUploadedFile(req.file.path, 'avatars', req.file.filename);
    }

    const updated = await updateUserPreferences(req.user!.id, {
      fullName: req.body.fullName,
      city: req.body.city,
      avatarUrl,
      boardTheme: req.body.boardTheme,
      appTheme: req.body.appTheme,
      fcmToken: req.body.fcmToken,
    });

    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
}

export async function changePinController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    await changeUserPin(req.user!.id, req.body.oldPin, req.body.newPin);
    res.json({ success: true, message: 'Kòd PIN nan chanje avèk siksè' });
  } catch (err) {
    next(err);
  }
}

export async function deleteAccountController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    await deleteUserAccount(req.user!.id, req.body.pin);
    res.json({ success: true, message: 'Kont ou efase nèt' });
  } catch (err) {
    next(err);
  }
}