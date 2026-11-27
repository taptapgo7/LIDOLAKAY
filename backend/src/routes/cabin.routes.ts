import { Router } from 'express';
import { authMiddleware, AuthRequest } from '../middlewares/auth.middleware';
import { adminMiddleware } from '../middlewares/admin.middleware';
import { adjustPlayerBalanceAtCabin, listServiceCabins } from '../services/cabin.service';

const router = Router();

router.get('/', async (_req, res, next) => {
  try {
    const cabins = await listServiceCabins();
    res.json({ success: true, data: cabins });
  } catch (err) {
    next(err);
  }
});

router.post('/adjust-balance', authMiddleware, adminMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const rawAction = String(req.body.action || 'CREDIT').toUpperCase();
    const action: 'CREDIT' | 'DEBIT' = rawAction === 'DEBIT' || rawAction === 'WITHDRAW' ? 'DEBIT' : 'CREDIT';
    const result = await adjustPlayerBalanceAtCabin({
      identifier: String(req.body.identifier || req.body.username || ''),
      action,
      amount: Number(req.body.amount || 0),
      cabinName: req.body.cabinName ? String(req.body.cabinName) : undefined,
      note: req.body.note ? String(req.body.note) : undefined,
    });
    res.json({ success: true, data: result });
  } catch (err) {
    next(err);
  }
});

export default router;
