import { Router } from 'express';
import { authMiddleware } from '../middlewares/auth.middleware';
import { uploadMiddleware } from '../middlewares/upload.middleware';
import {
  getMySupportMessagesController,
  sendSupportAttachmentController,
  sendSupportMessageController,
} from '../controllers/support.controller';

const router = Router();

router.get('/messages', authMiddleware, getMySupportMessagesController);
router.post('/messages', authMiddleware, sendSupportMessageController);
router.post('/messages/attachment', authMiddleware, uploadMiddleware.single('file'), sendSupportAttachmentController);

export default router;