import { Router } from 'express';
import { authMiddleware } from '../middlewares/auth.middleware';
import { uploadMiddleware } from '../middlewares/upload.middleware';
import { changePinController, deleteAccountController, getProfileController, updateProfileController } from '../controllers/user.controller';

const router = Router();

router.get('/me', authMiddleware, getProfileController);
router.patch('/me', authMiddleware, uploadMiddleware.single('avatar'), updateProfileController);
router.post('/change-pin', authMiddleware, changePinController);
router.post('/delete-account', authMiddleware, deleteAccountController);

export default router;