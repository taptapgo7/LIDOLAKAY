import { hashPin } from '../utils/hash.util';
import { prisma } from '../config/database';
import { uploadMiddleware } from '../middlewares/upload.middleware';
import { persistUploadedFile } from '../services/storage.service';
import { createAdminEvent, finalizeAdminEvent, listEventsWithLeaderboard } from '../services/event.service';
import { advanceToGoldChampionship } from '../services/championship.service';
import { getActiveSmsProvider, setActiveSmsProvider } from '../services/auth.service';
import { Router } from 'express';
import { authMiddleware } from '../middlewares/auth.middleware';
import { adminMiddleware } from '../middlewares/admin.middleware';
import {
  adminSendSupportReplyController,
  adminSupportConversationsController,
  adminSupportThreadController,
  getAdminOverviewController,
  listAdminTransactionsController,
  listAllMatchesController,
  listKycSubmissionsController,
  listPaymentConfigsController,
  listUsersController,
  reviewDepositController,
  reviewKycController,
  reviewWithdrawalController,
  toggleUserStatusController,
  upsertPaymentConfigController,
} from '../controllers/admin.controller';

const router = Router();

router.use(authMiddleware, adminMiddleware);

router.get('/overview', getAdminOverviewController);
router.get('/transactions', listAdminTransactionsController);
router.post('/transactions/:id/deposit', reviewDepositController);
router.post('/transactions/:id/withdrawal', reviewWithdrawalController);
router.get('/kyc', listKycSubmissionsController);
router.post('/kyc/:id/review', reviewKycController);
router.get('/users', listUsersController);
router.patch('/users/:id/status', toggleUserStatusController);
router.get('/matches', listAllMatchesController);
router.get('/payment-configs', listPaymentConfigsController);
router.post('/payment-configs', upsertPaymentConfigController);
router.get('/support/conversations', adminSupportConversationsController);
router.get('/support/:userId', adminSupportThreadController);
router.post('/support/:userId', adminSendSupportReplyController);

router.get('/sms-provider', async (_req, res, next) => {
  try {
    const provider = await getActiveSmsProvider();
    res.json({ success: true, data: { provider } });
  } catch (err) {
    next(err);
  }
});

router.post('/sms-provider', async (req, res, next) => {
  try {
    const provider = req.body.provider === 'BACKEND' ? 'BACKEND' : 'FIREBASE';
    await setActiveSmsProvider(provider);
    res.json({ success: true, data: { provider } });
  } catch (err) {
    next(err);
  }
});

router.get('/events', async (_req, res, next) => {
  try { res.json({ success: true, data: await listEventsWithLeaderboard() }); } catch (err) { next(err); }
});
router.post('/events', uploadMiddleware.single('banner'), async (req, res, next) => {
  try {
    const bannerUrl = req.file ? await persistUploadedFile(req.file.path, 'avatars', req.file.filename) : undefined;
    const prizes = typeof req.body.prizes === 'string' ? JSON.parse(req.body.prizes) : req.body.prizes;
    const ev = await createAdminEvent({
      title: String(req.body.title || ''),
      bannerUrl,
      rulesText: String(req.body.rulesText || ''),
      mode: req.body.mode === 'TWO_PLAYER' ? 'TWO_PLAYER' : 'FOUR_PLAYER',
      entryFee: Number(req.body.entryFee || 0),
      prizes,
      startsAt: String(req.body.startsAt),
      endsAt: String(req.body.endsAt),
    });
    res.status(201).json({ success: true, data: ev });
  } catch (err) { next(err); }
});
router.post('/events/:id/finalize', async (req, res, next) => {
  try { res.json({ success: true, data: await finalizeAdminEvent(String(req.params.id)) }); } catch (err) { next(err); }
});
router.patch('/users/:id/profile', async (req, res, next) => {
  try {
    const updated = await prisma.user.update({
      where: { id: String(req.params.id) },
      data: {
        ...(req.body.fullName ? { fullName: String(req.body.fullName).trim() } : {}),
        ...(req.body.username ? { username: String(req.body.username).trim().toLowerCase() } : {}),
        ...(req.body.phone ? { phone: String(req.body.phone).trim() } : {}),
        ...(req.body.email ? { email: String(req.body.email).trim().toLowerCase() } : {}),
        ...(req.body.city ? { city: String(req.body.city).trim() } : {}),
      },
    });
    res.json({ success: true, data: updated });
  } catch (err) { next(err); }
});

router.get('/users/:id/details', async (req, res, next) => {
  try {
    const userId = String(req.params.id);
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: { wallet: true },
    });
    if (!user) {
      res.status(404).json({ success: false, message: 'Jwè sa a pa jwenn' });
      return;
    }
    const deposits = await prisma.transaction.findMany({
      where: { userId, type: 'DEPOSIT' },
      orderBy: { createdAt: 'desc' },
      take: 25,
    });
    const withdrawals = await prisma.transaction.findMany({
      where: { userId, type: 'WITHDRAWAL' },
      orderBy: { createdAt: 'desc' },
      take: 25,
    });
    const raw = { ...user, deposits, withdrawals } as Record<string, unknown>;
    delete raw.passwordHash;
    delete raw.pinHash;
    res.json({ success: true, data: raw });
  } catch (err) {
    next(err);
  }
});

router.patch('/users/:id/full-control', async (req, res, next) => {
  try {
    const userId = String(req.params.id);
    const {
      fullName,
      username,
      phone,
      email,
      city,
      level,
      xp,
      isBlocked,
      newPassword,
      newPin,
      walletBalance,
    } = req.body;

    const updateData: Record<string, unknown> = {};
    if (fullName !== undefined && String(fullName).trim().length > 0) updateData.fullName = String(fullName).trim();
    if (username !== undefined && String(username).trim().length > 0) updateData.username = String(username).trim().toLowerCase();
    if (phone !== undefined && String(phone).trim().length > 0) updateData.phone = String(phone).trim();
    if (email !== undefined) updateData.email = String(email).trim().toLowerCase() || null;
    if (city !== undefined) updateData.city = String(city).trim();
    if (level !== undefined) updateData.level = Math.max(1, Number(level) || 1);
    if (xp !== undefined) updateData.xp = Math.max(0, Number(xp) || 0);
    if (typeof isBlocked === 'boolean') updateData.isBlocked = isBlocked;
    if (newPassword && String(newPassword).trim().length >= 6) {
      updateData.passwordHash = await hashPin(String(newPassword).trim());
    }
    if (newPin && /^\d{4}$/.test(String(newPin).trim())) {
      updateData.pinHash = await hashPin(String(newPin).trim());
    }

    const updated = await prisma.$transaction(async (tx) => {
      const u = await tx.user.update({
        where: { id: userId },
        data: updateData as never,
      });
      if (walletBalance !== undefined && !Number.isNaN(Number(walletBalance))) {
        await tx.wallet.upsert({
          where: { userId },
          update: { balance: Number(walletBalance) },
          create: { userId, balance: Number(walletBalance) },
        });
      }
      return u;
    });

    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
});

router.delete('/users/:id', async (req, res, next) => {
  try {
    const userId = String(req.params.id);
    await prisma.$transaction(async (tx) => {
      await tx.kycSubmission.deleteMany({ where: { userId } });
      await tx.transaction.deleteMany({ where: { userId } });
      await tx.matchPlayer.deleteMany({ where: { userId } });
      await tx.notification.deleteMany({ where: { userId } });
      await tx.communityMessage.deleteMany({ where: { userId } });
      await tx.adminEventEntry.deleteMany({ where: { userId } });
      await tx.wallet.deleteMany({ where: { userId } });
      await tx.user.delete({ where: { id: userId } });
    });
    res.json({ success: true, message: 'Kont itilizatè a efase nèt' });
  } catch (err) {
    next(err);
  }
});


router.get('/daily-bonuses', async (_req, res, next) => {
  try {
    const claims = await prisma.dailyBonusClaim.findMany({
      orderBy: { createdAt: 'desc' },
      take: 100,
      include: {
        user: { select: { id: true, fullName: true, username: true, phone: true, level: true, xp: true } },
      },
    });
    res.json({ success: true, data: claims });
  } catch (err) {
    next(err);
  }
});

router.get('/championships', async (_req, res, next) => {
  try {
    const list = await prisma.championship.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        _count: { select: { participants: true } },
      },
    });
    res.json({ success: true, data: list });
  } catch (err) {
    next(err);
  }
});

router.post('/championships/:id/advance-gold', async (req, res, next) => {
  try {
    const data = await advanceToGoldChampionship(String(req.params.id));
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

router.get('/community/messages', async (req, res, next) => {
  try {
    const room = String(req.query.room || 'GLOBAL');
    const messages = await prisma.communityMessage.findMany({
      where: { room },
      orderBy: { createdAt: 'desc' },
      take: 100,
      include: {
        user: { select: { id: true, fullName: true, username: true, level: true } },
      },
    });
    res.json({ success: true, data: messages });
  } catch (err) {
    next(err);
  }
});

router.delete('/community/messages/:id', async (req, res, next) => {
  try {
    await prisma.communityMessage.delete({ where: { id: String(req.params.id) } });
    res.json({ success: true, message: 'Mesaj efase' });
  } catch (err) {
    next(err);
  }
});

export default router;