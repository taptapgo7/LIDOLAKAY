import { Router } from 'express';
import { authMiddleware, AuthRequest } from '../middlewares/auth.middleware';
import { joinAdminEvent, listEventsWithLeaderboard } from '../services/event.service';

const router = Router();

router.get('/', authMiddleware, async (_req, res, next) => {
  try {
    res.json({ success: true, data: await listEventsWithLeaderboard() });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/join', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    res.status(201).json({ success: true, data: await joinAdminEvent(String(req.params.id), req.user!.id) });
  } catch (err) {
    next(err);
  }
});

export default router;