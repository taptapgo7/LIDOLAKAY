import { Router } from 'express';
import { authMiddleware } from '../middlewares/auth.middleware';
import { createMatchController, joinMatchController, listMatchesController, myMatchHistoryController } from '../controllers/match.controller';

const router = Router();

router.get('/open', authMiddleware, listMatchesController);
router.get('/history', authMiddleware, myMatchHistoryController);
router.post('/create', authMiddleware, createMatchController);
router.post('/join/:roomCode', authMiddleware, joinMatchController);
router.post('/join', authMiddleware, joinMatchController);

export default router;