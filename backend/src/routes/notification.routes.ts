import { Router } from 'express';
import { authMiddleware } from '../middlewares/auth.middleware';
import { listNotificationsController, markNotificationsReadController } from '../controllers/notification.controller';

const router = Router();

router.get('/', authMiddleware, listNotificationsController);
router.post('/read-all', authMiddleware, markNotificationsReadController);

export default router;