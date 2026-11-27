import { Response, NextFunction } from 'express';
import { AuthRequest } from '../middlewares/auth.middleware';
import { prisma } from '../config/database';
import { reviewKycSubmission } from '../services/kyc.service';
import { processDepositApproval, processWithdrawalApproval } from '../services/wallet.service';
import { createSupportMessage, getUserSupportMessages, listSupportConversations } from '../services/support.service';

export async function getAdminOverviewController(_req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const [totalUsers, activeMatches, pendingDeposits, pendingWithdrawals, pendingKycs, completedMatches, totalDepositsAgg, totalWithdrawalsAgg] =
      await Promise.all([
        prisma.user.count({ where: { role: 'PLAYER', isDeleted: false } }),
        prisma.match.count({ where: { status: { in: ['WAITING', 'IN_PROGRESS'] } } }),
        prisma.transaction.count({ where: { type: 'DEPOSIT', status: 'PENDING' } }),
        prisma.transaction.count({ where: { type: 'WITHDRAWAL', status: 'PENDING' } }),
        prisma.kycSubmission.count({ where: { status: 'PENDING' } }),
        prisma.match.aggregate({
          where: { status: 'COMPLETED' },
          _sum: { platformFee: true, totalPot: true },
          _count: true,
        }),
        prisma.transaction.aggregate({
          where: { type: 'DEPOSIT', status: 'COMPLETED' },
          _sum: { amount: true },
        }),
        prisma.transaction.aggregate({
          where: { type: 'WITHDRAWAL', status: 'COMPLETED' },
          _sum: { amount: true },
        }),
      ]);

    res.json({
      success: true,
      data: {
        totalUsers,
        activeMatches,
        pendingDeposits,
        pendingWithdrawals,
        pendingKycs,
        completedMatchesCount: completedMatches._count,
        totalPlatformRevenue: Number(completedMatches._sum.platformFee || 0),
        totalVolumeWagered: Number(completedMatches._sum.totalPot || 0),
        totalDeposits: Number(totalDepositsAgg._sum.amount || 0),
        totalWithdrawals: Number(totalWithdrawalsAgg._sum.amount || 0),
      },
    });
  } catch (err) {
    next(err);
  }
}

export async function listAdminTransactionsController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const type = req.query.type as 'DEPOSIT' | 'WITHDRAWAL' | undefined;
    const status = req.query.status as 'PENDING' | 'COMPLETED' | 'REJECTED' | undefined;

    const list = await prisma.transaction.findMany({
      where: {
        ...(type ? { type } : {}),
        ...(status ? { status } : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: 100,
      include: {
        user: { select: { id: true, fullName: true, username: true, phone: true } },
      },
    });
    res.json({ success: true, data: list });
  } catch (err) {
    next(err);
  }
}

export async function reviewDepositController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const updated = await processDepositApproval(String(req.params.id), Boolean(req.body.approved), req.body.adminNote);
    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
}

export async function reviewWithdrawalController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const updated = await processWithdrawalApproval(
      String(req.params.id),
      Boolean(req.body.approved),
      req.body.externalRef,
      req.body.adminNote
    );
    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
}

export async function listKycSubmissionsController(_req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const list = await prisma.kycSubmission.findMany({
      orderBy: { createdAt: 'desc' },
      take: 100,
      include: {
        user: { select: { id: true, fullName: true, username: true, phone: true, birthDate: true, city: true } },
      },
    });
    res.json({ success: true, data: list });
  } catch (err) {
    next(err);
  }
}

export async function reviewKycController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const updated = await reviewKycSubmission(String(req.params.id), Boolean(req.body.approved), req.body.rejectionReason);
    res.json({ success: true, data: updated });
  } catch (err) {
    next(err);
  }
}

export async function listUsersController(_req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const users = await prisma.user.findMany({
      where: { role: 'PLAYER', isDeleted: false },
      orderBy: { createdAt: 'desc' },
      include: { wallet: true },
    });
    const safeUsers = users.map(({ pinHash: _removed, ...u }) => u);
    res.json({ success: true, data: safeUsers });
  } catch (err) {
    next(err);
  }
}

export async function toggleUserStatusController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const user = await prisma.user.update({
      where: { id: String(req.params.id) },
      data: { isActive: Boolean(req.body.isActive) },
    });
    res.json({ success: true, data: { id: user.id, isActive: user.isActive } });
  } catch (err) {
    next(err);
  }
}

export async function listAllMatchesController(_req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const matches = await prisma.match.findMany({
      orderBy: { createdAt: 'desc' },
      take: 100,
      include: {
        players: {
          include: { user: { select: { username: true, phone: true } } },
        },
        winner: { select: { username: true } },
      },
    });
    res.json({ success: true, data: matches });
  } catch (err) {
    next(err);
  }
}

export async function listPaymentConfigsController(_req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const configs = await prisma.paymentConfig.findMany();
    res.json({ success: true, data: configs });
  } catch (err) {
    next(err);
  }
}

export async function upsertPaymentConfigController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const config = await prisma.paymentConfig.upsert({
      where: { method: req.body.method },
      update: {
        accountName: req.body.accountName,
        accountPhone: req.body.accountPhone,
        isActive: req.body.isActive !== undefined ? Boolean(req.body.isActive) : true,
      },
      create: {
        method: req.body.method,
        accountName: req.body.accountName,
        accountPhone: req.body.accountPhone,
        isActive: true,
      },
    });
    res.json({ success: true, data: config });
  } catch (err) {
    next(err);
  }
}

export async function adminSupportConversationsController(_req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const conversations = await listSupportConversations();
    res.json({ success: true, data: conversations });
  } catch (err) {
    next(err);
  }
}

export async function adminSupportThreadController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const thread = await getUserSupportMessages(String(req.params.userId));
    res.json({ success: true, data: thread });
  } catch (err) {
    next(err);
  }
}

export async function adminSendSupportReplyController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const msg = await createSupportMessage({
      senderId: req.user!.id,
      roomUserId: String(req.params.userId),
      content: req.body.content,
      isFromAdmin: true,
    });
    res.status(201).json({ success: true, data: msg });
  } catch (err) {
    next(err);
  }
}