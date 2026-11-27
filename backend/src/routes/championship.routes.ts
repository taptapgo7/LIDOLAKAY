import { Router } from 'express';
import { authMiddleware, AuthRequest } from '../middlewares/auth.middleware';
import { adminMiddleware } from '../middlewares/admin.middleware';
import {
  advanceToGoldChampionship,
  getMyGroupAndGoldBoard,
  joinChampionship,
  listChampionshipsForPlayers,
} from '../services/championship.service';

const router = Router();

router.get('/', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const data = await listChampionshipsForPlayers(req.user!.id);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/:id/board', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const data = await getMyGroupAndGoldBoard(String(req.params.id), req.user!.id);
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/join', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const forwarded = req.headers['x-forwarded-for'];
    const ipAddress = Array.isArray(forwarded)
      ? forwarded[0]
      : (forwarded?.split(',')[0] || req.socket.remoteAddress || '');
    const deviceId = String(req.headers['x-device-id'] || req.body?.deviceId || '');

    const data = await joinChampionship({
      championshipId: String(req.params.id),
      userId: req.user!.id,
      ipAddress,
      deviceId,
    });
    res.status(201).json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/advance-gold', authMiddleware, adminMiddleware, async (req, res, next) => {
  try {
    const data = await advanceToGoldChampionship(String(req.params.id));
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

export default router;