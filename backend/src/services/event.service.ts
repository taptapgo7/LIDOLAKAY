import { prisma } from '../config/database';
import { AppError } from '../middlewares/error.middleware';

export interface PrizeTier {
  rank: number;
  amount: number;
}

export async function listEventsWithLeaderboard() {
  await autoCloseExpiredEvents();
  const events = await prisma.adminEvent.findMany({
    orderBy: { createdAt: 'desc' },
    include: {
      entries: {
        orderBy: [
          { points: 'desc' },
          { firstPlaces: 'desc' },
          { captures: 'desc' },
          { joinedAt: 'asc' },
        ],
      },
    },
    take: 25,
  });

  const userIds = new Set<string>();
  for (const ev of events) {
    for (const en of ev.entries) userIds.add(en.userId);
  }

  const users = await prisma.user.findMany({
    where: { id: { in: Array.from(userIds) } },
    select: { id: true, fullName: true, username: true, avatarUrl: true, level: true },
  });
  const userMap = new Map(users.map((u) => [u.id, u]));

  return events.map((ev) => ({
    ...ev,
    prizes: JSON.parse(ev.prizesJson) as PrizeTier[],
    leaderboard: ev.entries.map((en, idx) => ({
      ...en,
      rank: en.finalRank ?? idx + 1,
      user: userMap.get(en.userId) || { fullName: 'Jwè', username: 'jwe', level: 1, avatarUrl: null },
    })),
  }));
}

export async function createAdminEvent(input: {
  title: string;
  bannerUrl?: string;
  rulesText: string;
  mode: 'TWO_PLAYER' | 'FOUR_PLAYER';
  entryFee: number;
  prizes: PrizeTier[];
  startsAt: string;
  endsAt: string;
}) {
  if (!input.title || input.title.trim().length < 3) throw new AppError('Tit evènman an obligatwa');
  if (input.entryFee < 0) throw new AppError('Frè enskripsyon an pa ka negatif');
  if (!Array.isArray(input.prizes) || input.prizes.length === 0) throw new AppError('Mete omwen prim pou 1ye plas la');

  const start = new Date(input.startsAt);
  const end = new Date(input.endsAt);
  if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime()) || end <= start) {
    throw new AppError('Dat finisman evènman an dwe apre dat kòmansman an');
  }

  const cleanPrizes = input.prizes
    .map((p, idx) => ({ rank: idx + 1, amount: Number(p.amount) || 0 }))
    .filter((p) => p.amount > 0);

  return prisma.adminEvent.create({
    data: {
      title: input.title.trim(),
      bannerUrl: input.bannerUrl || null,
      rulesText: input.rulesText.trim(),
      mode: input.mode === 'TWO_PLAYER' ? 'TWO_PLAYER' : 'FOUR_PLAYER',
      entryFee: Number(input.entryFee),
      prizesJson: JSON.stringify(cleanPrizes),
      startsAt: start,
      endsAt: end,
      status: 'ACTIVE',
    },
  });
}

export async function joinAdminEvent(eventId: string, userId: string) {
  const event = await prisma.adminEvent.findUnique({ where: { id: eventId } });
  if (!event) throw new AppError('Evènman sa a pa egziste', 404);
  if (event.status !== 'ACTIVE' || new Date() > event.endsAt) throw new AppError('Enskripsyon pou evènman sa a fèmen');

  const existing = await prisma.adminEventEntry.findUnique({
    where: { eventId_userId: { eventId, userId } },
  });
  if (existing) throw new AppError('Ou deja enskri nan evènman sa a');

  const user = await prisma.user.findUnique({ where: { id: userId }, include: { wallet: true } });
  if (!user || !user.wallet) throw new AppError('Kont itilizatè pa valid', 404);
  if (Number(user.wallet.balance) < event.entryFee) throw new AppError('Balans ou pa sifi pou peye frè enskripsyon evènman sa a');

  return prisma.$transaction(async (tx) => {
    if (event.entryFee > 0) {
      await tx.wallet.update({ where: { userId }, data: { balance: { decrement: event.entryFee } } });
    }
    return tx.adminEventEntry.create({ data: { eventId, userId } });
  });
}

export async function finalizeAdminEvent(eventId: string) {
  const event = await prisma.adminEvent.findUnique({
    where: { id: eventId },
    include: {
      entries: {
        orderBy: [{ points: 'desc' }, { firstPlaces: 'desc' }, { captures: 'desc' }, { joinedAt: 'asc' }],
      },
    },
  });
  if (!event || event.status === 'COMPLETED') return event;

  const prizes = JSON.parse(event.prizesJson) as PrizeTier[];
  return prisma.$transaction(async (tx) => {
    for (let i = 0; i < event.entries.length; i++) {
      const entry = event.entries[i];
      const rank = i + 1;
      const prizeObj = prizes.find((pr) => pr.rank === rank);
      const prizeAmount = prizeObj ? prizeObj.amount : 0;

      await tx.adminEventEntry.update({
        where: { id: entry.id },
        data: { finalRank: rank, prizeWon: prizeAmount },
      });

      if (prizeAmount > 0) {
        await tx.wallet.update({ where: { userId: entry.userId }, data: { balance: { increment: prizeAmount } } });
        await tx.notification.create({
          data: {
            userId: entry.userId,
            title: `Felisitasyon! Plas #${rank} nan ${event.title}`,
            body: `Ou ranpòte ${prizeAmount.toFixed(0)} HTG sou bous Lido Lakay ou!`,
            type: 'EVENT_PRIZE',
          },
        });
      }
    }
    return tx.adminEvent.update({ where: { id: eventId }, data: { status: 'COMPLETED', completedAt: new Date() } });
  });
}

export async function autoCloseExpiredEvents() {
  const expired = await prisma.adminEvent.findMany({ where: { status: 'ACTIVE', endsAt: { lte: new Date() } } });
  for (const ev of expired) await finalizeAdminEvent(ev.id);
}