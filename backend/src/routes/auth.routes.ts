import { verifyUserEmailCode, resendUserEmailCode } from '../services/auth.service';
import { authMiddleware, AuthRequest } from '../middlewares/auth.middleware';
import {
  confirmForgotPassword,
  confirmForgotPin,
  loginWithIdentifierAndPassword,
  registerPlayerAccount,
  requestForgotPassword,
  requestForgotPin,
  verifyAppLockPin,
} from '../services/auth.service';
import { Router } from 'express';
import {
  checkPhoneController,
  loginController,
  registerController,
  resendOtpController,
  sendEmailOtpController,
  verifyEmailOtpController,
  verifyFirebaseOtpController,
  verifyOtpController,
} from '../controllers/auth.controller';
import { uploadMiddleware } from '../middlewares/upload.middleware';
import { authStrictLimiter } from '../middlewares/rateLimit.middleware';

const router = Router();

router.post('/check-phone', authStrictLimiter, checkPhoneController);
router.post('/resend-otp', authStrictLimiter, resendOtpController);
router.post('/verify-otp', authStrictLimiter, verifyOtpController);
router.post('/verify-firebase-otp', authStrictLimiter, verifyFirebaseOtpController);
router.post('/send-email-otp', authStrictLimiter, sendEmailOtpController);
router.post('/verify-email-otp', authStrictLimiter, verifyEmailOtpController);
router.post('/register', authStrictLimiter, uploadMiddleware.single('avatar'), registerController);
router.post('/login', authStrictLimiter, loginController);

router.post('/forgot-pin/request', authStrictLimiter, async (req, res, next) => {
  try {
    const identifier = String(req.body.identifier || req.body.email || req.body.phone || '');
    res.json({ success: true, data: await requestForgotPin(identifier) });
  } catch (err) {
    next(err);
  }
});

router.post('/forgot-pin/confirm', authStrictLimiter, async (req, res, next) => {
  try {
    const identifier = String(req.body.identifier || req.body.email || req.body.phone || '');
    res.json({
      success: true,
      data: await confirmForgotPin(identifier, String(req.body.code || ''), String(req.body.newPin || '')),
    });
  } catch (err) {
    next(err);
  }
});

router.post('/forgot-password/request', authStrictLimiter, async (req, res, next) => {
  try {
    const identifier = String(req.body.identifier || req.body.email || req.body.username || '');
    res.json({ success: true, data: await requestForgotPassword(identifier) });
  } catch (err) {
    next(err);
  }
});

router.post('/forgot-password/confirm', authStrictLimiter, async (req, res, next) => {
  try {
    const identifier = String(req.body.identifier || req.body.email || req.body.username || '');
    res.json({
      success: true,
      data: await confirmForgotPassword(identifier, String(req.body.code || ''), String(req.body.newPassword || '')),
    });
  } catch (err) {
    next(err);
  }
});

router.post('/register-account', async (req, res, next) => {
  try {
    const result = await registerPlayerAccount(req.body);
    res.status(201).json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

router.post('/login-password', async (req, res, next) => {
  try {
    const result = await loginWithIdentifierAndPassword(
      String(req.body.identifier || ''),
      String(req.body.password || '')
    );
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

router.post('/verify-pin', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const result = await verifyAppLockPin(
      String((req as any).userId || req.user?.id || (req.user as any)?.userId || (req.user as any)?.sub || ''),
      String(req.body.pin || '')
    );
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

router.post('/verify-email', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const userId = String((req as any).userId || req.user?.id || (req.user as any)?.userId || (req.user as any)?.sub || '');
    const code = String(req.body.code || '').trim();
    const result = await verifyUserEmailCode(userId, code);
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

router.post('/resend-email-code', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const userId = String((req as any).userId || req.user?.id || (req.user as any)?.userId || (req.user as any)?.sub || '');
    const result = await resendUserEmailCode(userId);
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

export default router;
