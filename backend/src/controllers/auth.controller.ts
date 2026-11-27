import { Request, Response, NextFunction } from 'express';
import {
  checkPhoneExists,
  issuePhoneOtp,
  loginUser,
  normalizePhone,
  registerUser,
  sendEmailVerificationCode,
  verifyEmailOtp,
  verifyFirebasePhoneToken,
  verifyPhoneOtp,
} from '../services/auth.service';
import { persistUploadedFile } from '../services/storage.service';

export async function checkPhoneController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const result = await checkPhoneExists(String(req.body.phone || ''));
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
}

export async function resendOtpController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const phone = normalizePhone(String(req.body.phone || ''));
    const { code, sentViaSms } = await issuePhoneOtp(phone);
    res.json({
      success: true,
      data: {
        phone,
        otpSent: true,
        devOtp: !sentViaSms && process.env.NODE_ENV !== 'production' ? code : undefined,
      },
    });
  } catch (err) {
    next(err);
  }
}

export async function verifyOtpController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const result = await verifyPhoneOtp(String(req.body.phone || ''), String(req.body.code || ''));
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
}

export async function sendEmailOtpController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const result = await sendEmailVerificationCode(String(req.body.email || ''));
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
}

export async function verifyEmailOtpController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const result = await verifyEmailOtp(String(req.body.email || ''), String(req.body.code || ''));
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
}

export async function registerController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    let avatarUrl: string | undefined;
    if (req.file) {
      avatarUrl = await persistUploadedFile(req.file.path, 'avatars', req.file.filename);
    }

    const result = await registerUser({
      phone: req.body.phone,
      email: req.body.email,
      pin: req.body.pin,
      fullName: req.body.fullName,
      username: req.body.username,
      city: req.body.city,
      birthDate: req.body.birthDate,
      avatarUrl,
      referralCode: req.body.referralCode,
    });

    res.status(201).json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
}

export async function loginController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const result = await loginUser(req.body.phone, req.body.pin);
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
}
export async function verifyFirebaseOtpController(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const result = await verifyFirebasePhoneToken(String(req.body.phone || ''), String(req.body.idToken || ''));
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
}