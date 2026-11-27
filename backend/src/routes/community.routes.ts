import { Router } from 'express';
import { prisma } from '../config/database';
import { authMiddleware, AuthRequest } from '../middlewares/auth.middleware';
import { AppError } from '../middlewares/error.middleware';

const router = Router();

router.get('/messages', authMiddleware, async (req, res, next) => {
  try {
    const room = String(req.query.room || 'GLOBAL');
    const messages = await prisma.communityMessage.findMany({
      where: { room },
      orderBy: { createdAt: 'desc' },
      take: 60,
      include: { user: { select: { id: true, fullName: true, username: true, avatarUrl: true, level: true } } },
    });
    res.json({ success: true, data: messages.reverse() });
  } catch (err) {
    next(err);
  }
});

router.post('/messages', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const content = String(req.body.content || '').trim();
    const emoji = req.body.emoji ? String(req.body.emoji).trim() : null;
    const room = String(req.body.room || 'GLOBAL');
    if (!content && !emoji) throw new AppError('Ekri yon mesaj oswa chwazi yon emoji');
    if (content.length > 220) throw new AppError('Mesaj la pa dwe depase 220 karaktè');

    const msg = await prisma.communityMessage.create({
      data: { userId: req.user!.id, room, content, emoji },
      include: { user: { select: { id: true, fullName: true, username: true, avatarUrl: true, level: true } } },
    });
    res.status(201).json({ success: true, data: msg });
  } catch (err) {
    next(err);
  }
});

export default router;