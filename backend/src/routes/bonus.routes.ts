import { Router, Request, Response, NextFunction } from 'express';
import { PrismaClient, PaymentMethod, TransactionType, TransactionStatus } from '@prisma/client';
import { authMiddleware } from '../middlewares/auth.middleware';

const router = Router();
const prisma = new PrismaClient();

const DAILY_REWARDS = [
  { day: 1, xp: 25, bonus: 0 },
  { day: 2, xp: 40, bonus: 0 },
  { day: 3, xp: 60, bonus: 0 },
  { day: 4, xp: 85, bonus: 0 },
  { day: 5, xp: 110, bonus: 0 },
  { day: 6, xp: 145, bonus: 0 },
  { day: 7, xp: 200, bonus: 10 },
];

function getDateKey(date: Date): string {
  return date.toISOString().slice(0, 10);
}

function computeLevel(xp: number, totalMatches = 0): number {
  if (xp <= 0 && totalMatches <= 0) return 0;
  let level = 1;
  while (150 * level + 50 * level * level <= xp) {
    level += 1;
  }
  return level;
}

router.get('/daily', authMiddleware, async (req: Request, res: Response, next: NextFunction) => {
  try {
    const userId = (req as Request & { userId?: string }).userId;
    if (!userId) {
      res.status(401).json({ success: false, message: 'Unauthorized' });
      return;
    }

    const now = new Date();
    const todayKey = getDateKey(now);
    const yesterdayKey = getDateKey(new Date(now.getTime() - 86400000));

    const claims = await prisma.dailyBonusClaim.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 30,
    });

    const todayClaim = claims.find((c) => c.claimedDateKey === todayKey) ?? null;
    const latestClaim = claims[0] ?? null;

    let streak = 0;
    if (todayClaim) {
      streak = todayClaim.streakDay;
    } else if (latestClaim && latestClaim.claimedDateKey === yesterdayKey) {
      streak = latestClaim.streakDay;
    }

    const nextDay = todayClaim
      ? todayClaim.streakDay
      : streak >= 7
      ? 1
      : streak + 1;

    const currentReward = DAILY_REWARDS.find((r) => r.day === nextDay) ?? DAILY_REWARDS[0];

    res.json({
      success: true,
      data: {
        claimedToday: Boolean(todayClaim),
        todayKey,
        streakCount: streak,
        nextDay,
        totalClaimedCount: claims.length,
        todayReward: currentReward,
        days: DAILY_REWARDS.map((r) => ({
          day: r.day,
          xp: r.xp,
          bonus: r.bonus,
          claimed: todayClaim ? r.day <= todayClaim.streakDay : r.day <= streak,
          isToday: r.day === nextDay,
        })),
      },
    });
  } catch (err) {
    next(err);
  }
});

router.post('/daily/claim', authMiddleware, async (req: Request, res: Response, next: NextFunction) => {
  try {
    const userId = (req as Request & { userId?: string }).userId;
    if (!userId) {
      res.status(401).json({ success: false, message: 'Unauthorized' });
      return;
    }

    const now = new Date();
    const todayKey = getDateKey(now);
    const yesterdayKey = getDateKey(new Date(now.getTime() - 86400000));

    const result = await prisma.$transaction(async (tx) => {
      const existingToday = await tx.dailyBonusClaim.findUnique({
        where: {
          userId_claimedDateKey: {
            userId,
            claimedDateKey: todayKey,
          },
        },
      });

      if (existingToday) {
        return { alreadyClaimed: true as const };
      }

      const lastClaim = await tx.dailyBonusClaim.findFirst({
        where: { userId },
        orderBy: { createdAt: 'desc' },
      });

      const previousStreak =
        lastClaim && lastClaim.claimedDateKey === yesterdayKey ? lastClaim.streakDay : 0;
      const streakDay = previousStreak >= 7 ? 1 : previousStreak + 1;
      const reward = DAILY_REWARDS.find((r) => r.day === streakDay) ?? DAILY_REWARDS[0];

      const claim = await tx.dailyBonusClaim.create({
        data: {
          userId,
          streakDay,
          xpAwarded: reward.xp,
          bonusCredit: reward.bonus,
          claimedDateKey: todayKey,
        },
      });

      const currentUser = await tx.user.findUnique({
        where: { id: userId },
        select: { xp: true, wins: true, losses: true },
      });

      const nextXp = (currentUser?.xp ?? 0) + reward.xp;
      const totalMatches = (currentUser?.wins ?? 0) + (currentUser?.losses ?? 0);
      const nextLevel = computeLevel(nextXp, totalMatches);

      const updatedUser = await tx.user.update({
        where: { id: userId },
        data: {
          xp: nextXp,
          level: nextLevel,
        },
      });

      if (reward.bonus > 0) {
        await tx.wallet.upsert({
          where: { userId },
          update: {
            balance: { increment: reward.bonus },
          },
          create: {
            userId,
            balance: reward.bonus,
          },
        });

        await tx.transaction.create({
          data: {
            userId,
            type: TransactionType.REFERRAL_BONUS,
            method: PaymentMethod.SYSTEM,
            amount: reward.bonus,
            status: TransactionStatus.COMPLETED,
            externalRef: 'DAILY_DAY_7',
            adminNote: 'Bonis Chak Jou - Jou 7',
          },
        });
      }

      await tx.notification.create({
        data: {
          userId,
          title: 'Bonis Chak Jou - Jou ' + streakDay,
          body: reward.bonus > 0
            ? 'Ou resevwa +' + reward.xp + ' XP ak +' + reward.bonus + ' HTG nan bous ou!'
            : 'Ou resevwa +' + reward.xp + ' XP pou koneksyon chak jou ou.',
          type: 'DAILY_BONUS',
        },
      });

      return {
        alreadyClaimed: false as const,
        claim,
        reward,
        xp: updatedUser.xp,
        level: updatedUser.level,
      };
    });

    if (result.alreadyClaimed) {
      res.status(409).json({
        success: false,
        message: 'Ou deja reklame bonis chak jou ou pou jodi a.',
      });
      return;
    }

    res.status(201).json({
      success: true,
      message: 'Bonis chak jou reklame avèk siksè!',
      data: result,
    });
  } catch (err) {
    next(err);
  }
});

export default router;