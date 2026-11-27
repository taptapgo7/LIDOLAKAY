import { Router } from 'express';
import { authMiddleware } from '../middlewares/auth.middleware';
import { uploadMiddleware } from '../middlewares/upload.middleware';
import { getMyKycStatusController, submitKycController } from '../controllers/kyc.controller';

const router = Router();

router.get('/status', authMiddleware, getMyKycStatusController);
router.post(
  '/submit',
  authMiddleware,
  uploadMiddleware.fields([
    { name: 'idFront', maxCount: 1 },
    { name: 'selfie', maxCount: 1 },
  ]),
  submitKycController
);

export default router;