import { prisma } from '../config/database';
import { AppError } from '../middlewares/error.middleware';
import { sendPushNotification } from './fcm.service';

export const SEVEN_TIERS = [
  { tierIndex: 1, title: 'Chanpyona Gold — Kategori 250 HTG', entryFee: 250 },
  { tierIndex: 2, title: 'Chanpyona Gold — Kategori 500 HTG', entryFee: 500 },
  { tierIndex: 3, title: 'Chanpyona Gold — Kategori 750 HTG', entryFee: 750 },
  { tierIndex: 4, title: 'Chanpyona Gold — Kategori 1,000 HTG', entryFee: 1000 },
  { tierIndex: 5, title: 'Chanpyona Gold — Kategori 1,500 HTG', entryFee: 1500 },
  { tierIndex: 6, title: 'Chanpyona Gold — Kategori 2,000 HTG', entryFee: 2000 },
  { tierIndex: 7, title: 'Chanpyona Gold — Kategori 2,500 HTG', entryFee: 2500 },
];

export function computeGoldPrizes(entryFee: number, totalSlots = 160) {
  const totalPool = entryFee * totalSlots;
  // Repatisyon egzak: 50k / 35k / 25k sou 160k (68.75% prim gayan, 31.25% entèn platfòm)
  const firstPrize = Math.round(totalPool * 0.3125);
  const secondPrize = Math.round(totalPool * 0.21875);
  const thirdPrize = Math.round(totalPool * 0.15625);
  const internalPlatformCut = totalPool - (firstPrize + secondPrize + thirdPrize);
  return { firstPrize, secondPrize, thirdPrize, internalPlatformCut };
}

export async function seedDefaultChampionships(): Promise<void> {
  const activeCount = await prisma.championship.count({
    where: { phase: { not: 'COMPLETED' } },
  });
  if (activeCount >= 7) return;

  const baseStart = new Date();
  baseStart.setUTCHours(23, 0, 0, 0); // 7:00 PM Ayiti (UTC-4)
  if (baseStart <= new Date()) {
    baseStart.setUTCDate(baseStart.getUTCDate() + 1);
  }

  for (const tier of SEVEN_TIERS) {
    const code = `GOLD-T${tier.tierIndex}-${Date.now().toString().slice(-4)}`;
    const existsTier = await prisma.championship.findFirst({
      where: { tierIndex: tier.tierIndex, phase: { not: 'COMPLETED' } },
    });
    if (existsTier) continue;

    const prizes = computeGoldPrizes(tier.entryFee, 160);
    await prisma.championship.create({
      data: {
        code,
        title: tier.title,
        tierIndex: tier.tierIndex,
        entryFee: tier.entryFee,
        maxParticipants: 160,
        groupSize: 16,
        poolSize: 4,
        phase: 'REGISTRATION',
        firstPrize: prizes.firstPrize,
        secondPrize: prizes.secondPrize,
        thirdPrize: prizes.thirdPrize,
        internalPlatformCut: prizes.internalPlatformCut,
        startsAt: baseStart,
        matchHourUtc: 23,
      },
    });
  }
}

export async function listChampionshipsForPlayers(userId: string) {
  await seedDefaultChampionships();
  const list = await prisma.championship.findMany({
    orderBy: [{ tierIndex: 'asc' }, { createdAt: 'desc' }],
    include: {
      _count: { select: { participants: true } },
      participants: true,
    },
  });

  const titleCounts = new Map<string, { first: number; second: number; third: number }>();
  const allUserIds = new Set<string>([userId]);

  for (const c of list) {
    for (const p of c.participants) {
      allUserIds.add(p.userId);
      if (p.finalRank === 1 || p.finalRank === 2 || p.finalRank === 3) {
        const cur = titleCounts.get(p.userId) ?? { first: 0, second: 0, third: 0 };
        if (p.finalRank === 1) cur.first += 1;
        if (p.finalRank === 2) cur.second += 1;
        if (p.finalRank === 3) cur.third += 1;
        titleCounts.set(p.userId, cur);
      }
    }
  }

  const users = await prisma.user.findMany({
    where: { id: { in: Array.from(allUserIds) } },
    select: { id: true, fullName: true, username: true, avatarUrl: true, createdAt: true, wins: true, losses: true },
  });
  const userMap = new Map(users.map((u) => [u.id, u]));

  const currentUserInfo = userMap.get(userId);
  const myTitles = titleCounts.get(userId) ?? { first: 0, second: 0, third: 0 };

  return list.map((c) => {
    const podiumRaw = c.participants
      .filter((p) => p.finalRank === 1 || p.finalRank === 2 || p.finalRank === 3)
      .sort((a, b) => (a.finalRank ?? 99) - (b.finalRank ?? 99));

    const podiumWinners = podiumRaw.map((p) => {
      const u = userMap.get(p.userId);
      const t = titleCounts.get(p.userId) ?? { first: 0, second: 0, third: 0 };
      const defaultPrize = p.finalRank === 1 ? c.firstPrize : (p.finalRank === 2 ? c.secondPrize : c.thirdPrize);
      return {
        rank: p.finalRank,
        userId: p.userId,
        fullName: u?.fullName || u?.username || 'Jwè Lido Lakay',
        username: u?.username || 'jwe',
        avatarUrl: u?.avatarUrl || null,
        prizeWon: p.prizeWon > 0 ? p.prizeWon : defaultPrize,
        joinedAt: p.joinedAt,
        titlesFirst: t.first,
        titlesSecond: t.second,
        titlesThird: t.third,
      };
    });

    return {
      id: c.id,
      code: c.code,
      title: c.title,
      tierIndex: c.tierIndex,
      entryFee: c.entryFee,
      maxParticipants: c.maxParticipants,
      groupSize: c.groupSize,
      poolSize: c.poolSize,
      phase: c.phase,
      firstPrize: c.firstPrize,
      secondPrize: c.secondPrize,
      thirdPrize: c.thirdPrize,
      startsAt: c.startsAt,
      goldStartsAt: c.goldStartsAt,
      registeredCount: c._count.participants,
      myEntry: c.participants.find((p) => p.userId === userId) || null,
      podiumWinners,
      myProfileStats: {
        memberSince: currentUserInfo?.createdAt ?? null,
        totalMatches: (currentUserInfo?.wins ?? 0) + (currentUserInfo?.losses ?? 0),
        titlesFirst: myTitles.first,
        titlesSecond: myTitles.second,
        titlesThird: myTitles.third,
      },
    };
  });
}

export async function joinChampionship(params: {
  championshipId: string;
  userId: string;
  ipAddress?: string;
  deviceId?: string;
}) {
  const { championshipId, userId, ipAddress, deviceId } = params;
  const champ = await prisma.championship.findUnique({
    where: { id: championshipId },
    include: { participants: true },
  });
  if (!champ) throw new AppError('Chanpyona sa a pa egziste', 404);
  if (champ.phase !== 'REGISTRATION') {
    throw new AppError('Enskripsyon pou chanpyona sa a fèmen');
  }
  if (champ.participants.length >= champ.maxParticipants) {
    throw new AppError('Chanpyona sa a gentan plen (160/160 patisipan)');
  }

  const alreadyIn = champ.participants.find((p) => p.userId === userId);
  if (alreadyIn) {
    throw new AppError('Ou deja enskri nan chanpyona sa a');
  }

  // SEKIRITE STRIK: YON SÈL IP / YON SÈL APARÈY PA CHANPYONA
  const cleanIp = (ipAddress || '').trim();
  const cleanDevice = (deviceId || '').trim();
  if (cleanIp) {
    const sameIp = champ.participants.find((p) => p.ipAddress && p.ipAddress === cleanIp);
    if (sameIp) {
      throw new AppError('Sekirite: Yon sèl koneksyon / IP otorize pa chanpyona.', 403);
    }
  }
  if (cleanDevice) {
    const sameDevice = champ.participants.find((p) => p.deviceId && p.deviceId === cleanDevice);
    if (sameDevice) {
      throw new AppError('Sekirite: Aparèy sa a deja gen yon kont ki enskri nan chanpyona a.', 403);
    }
  }

  const user = await prisma.user.findUnique({
    where: { id: userId },
    include: { wallet: true },
  });
  if (!user || !user.wallet) throw new AppError('Kont itilizatè pa valid', 404);
  if (Number(user.wallet.balance) < champ.entryFee) {
    throw new AppError('Balans ou pa sifi pou peye enskripsyon chanpyona sa a');
  }

  const index = champ.participants.length; // 0..159
  const groupNumber = Math.floor(index / champ.groupSize) + 1; // 1..10
  const poolIdx = Math.floor((index % champ.groupSize) / champ.poolSize); // 0..3
  const poolLetters = ['A', 'B', 'C', 'D'];
  const poolCode = poolLetters[poolIdx] || 'A';

  const created = await prisma.$transaction(async (tx) => {
    await tx.wallet.update({
      where: { userId },
      data: { balance: { decrement: champ.entryFee } },
    });

    const participant = await tx.championshipParticipant.create({
      data: {
        championshipId,
        userId,
        groupNumber,
        poolCode,
        ipAddress: cleanIp || null,
        deviceId: cleanDevice || null,
      },
    });

    // Tcheke si poul 4 ekip la vin plen (4 jwè) -> Jenere 6 match 1v1 (3 jounen)
    const poolMembers = await tx.championshipParticipant.findMany({
      where: { championshipId, groupNumber, poolCode },
      orderBy: { joinedAt: 'asc' },
    });

    if (poolMembers.length === 4) {
      const [p1, p2, p3, p4] = poolMembers;
      const baseDate = new Date(champ.startsAt);
      const day1 = new Date(baseDate);
      const day2 = new Date(baseDate);
      day2.setUTCDate(day2.getUTCDate() + 1);
      const day3 = new Date(baseDate);
      day3.setUTCDate(day3.getUTCDate() + 2);

      await tx.championshipMatch.createMany({
        data: [
          { championshipId, stage: 'POOL', groupNumber, poolCode, matchDay: 1, scheduledAt: day1, player1Id: p1.userId, player2Id: p2.userId },
          { championshipId, stage: 'POOL', groupNumber, poolCode, matchDay: 1, scheduledAt: day1, player1Id: p3.userId, player2Id: p4.userId },
          { championshipId, stage: 'POOL', groupNumber, poolCode, matchDay: 2, scheduledAt: day2, player1Id: p1.userId, player2Id: p3.userId },
          { championshipId, stage: 'POOL', groupNumber, poolCode, matchDay: 2, scheduledAt: day2, player1Id: p2.userId, player2Id: p4.userId },
          { championshipId, stage: 'POOL', groupNumber, poolCode, matchDay: 3, scheduledAt: day3, player1Id: p1.userId, player2Id: p4.userId },
          { championshipId, stage: 'POOL', groupNumber, poolCode, matchDay: 3, scheduledAt: day3, player1Id: p2.userId, player2Id: p3.userId },
        ],
      });
    }

    return participant;
  });

  await sendPushNotification(
    userId,
    `Enskripsyon Konfime — ${champ.title}`,
    `Ou plase nan Gwoup ${groupNumber} (Poul ${poolCode}). Prepare w pou 3 match 1v1 ou yo!`,
    'COMPETITION'
  );

  return created;
}

export async function getMyGroupAndGoldBoard(championshipId: string, userId: string) {
  const champ = await prisma.championship.findUnique({ where: { id: championshipId } });
  if (!champ) throw new AppError('Chanpyona sa a pa egziste', 404);

  const myEntry = await prisma.championshipParticipant.findUnique({
    where: { championshipId_userId: { championshipId, userId } },
  });

  const targetGroup = myEntry?.groupNumber ?? 1;

  // Chak jwè wè SÈLMAN rezilta ak klasman gwoup pal
  const groupParticipants = await prisma.championshipParticipant.findMany({
    where: { championshipId, groupNumber: targetGroup },
    orderBy: [{ points: 'desc' }, { wins: 'desc' }, { pawnsIn: 'desc' }, { joinedAt: 'asc' }],
  });

  const groupMatches = await prisma.championshipMatch.findMany({
    where: { championshipId, groupNumber: targetGroup },
    orderBy: [{ matchDay: 'asc' }, { scheduledAt: 'asc' }],
  });

  // Lis 32 kalifye ofisyèl Chanpyona Gold la (lè yo pibliye)
  const goldQualifiers = await prisma.championshipParticipant.findMany({
    where: { championshipId, qualifiedForGold: true },
    orderBy: [{ goldPoolCode: 'asc' }, { goldPoints: 'desc' }, { points: 'desc' }],
  });

  const allUserIds = new Set<string>();
  groupParticipants.forEach((p) => allUserIds.add(p.userId));
  goldQualifiers.forEach((p) => allUserIds.add(p.userId));

  const users = await prisma.user.findMany({
    where: { id: { in: Array.from(allUserIds) } },
    select: { id: true, fullName: true, username: true, avatarUrl: true, level: true },
  });
  const uMap = new Map(users.map((u) => [u.id, u]));

  return {
    championship: {
      id: champ.id,
      title: champ.title,
      entryFee: champ.entryFee,
      phase: champ.phase,
      firstPrize: champ.firstPrize,
      secondPrize: champ.secondPrize,
      thirdPrize: champ.thirdPrize,
      startsAt: champ.startsAt,
      goldStartsAt: champ.goldStartsAt,
    },
    myEntry,
    groupNumber: targetGroup,
    standings: groupParticipants.map((p, idx) => ({
      ...p,
      rank: idx + 1,
      user: uMap.get(p.userId) || { fullName: 'Jwè', username: 'jwe', avatarUrl: null, level: 1 },
    })),
    matches: groupMatches.map((m) => ({
      ...m,
      player1: uMap.get(m.player1Id) || { fullName: 'Jwè 1', username: 'jwe1' },
      player2: uMap.get(m.player2Id) || { fullName: 'Jwè 2', username: 'jwe2' },
    })),
    goldQualifiers: goldQualifiers.map((q, idx) => ({
      ...q,
      seed: idx + 1,
      user: uMap.get(q.userId) || { fullName: 'Kalifye', username: 'gold', avatarUrl: null, level: 1 },
    })),
  };
}

export async function advanceToGoldChampionship(championshipId: string) {
  const champ = await prisma.championship.findUnique({ where: { id: championshipId } });
  if (!champ) throw new AppError('Chanpyona pa egziste', 404);

  const allParticipants = await prisma.championshipParticipant.findMany({
    where: { championshipId },
    orderBy: [{ groupNumber: 'asc' }, { points: 'desc' }, { wins: 'desc' }, { pawnsIn: 'desc' }],
  });

  // Pran 3 meyè nan chak gwoup (1..10) + 2 meyè 4yèm plas = 32 kalifye
  const top3PerGroup: typeof allParticipants = [];
  const fourthPlaces: typeof allParticipants = [];

  for (let g = 1; g <= 10; g++) {
    const gList = allParticipants.filter((p) => p.groupNumber === g);
    top3PerGroup.push(...gList.slice(0, 3));
    if (gList[3]) fourthPlaces.push(gList[3]);
  }

  fourthPlaces.sort((a, b) => b.points - a.points || b.wins - a.wins || b.pawnsIn - a.pawnsIn);
  const qualifiers = [...top3PerGroup, ...fourthPlaces.slice(0, 2)].slice(0, 32);

  const goldStart = new Date();
  goldStart.setUTCDate(goldStart.getUTCDate() + 2); // 2 jou repo anvan Chanpyona Gold lan
  goldStart.setUTCHours(champ.matchHourUtc, 0, 0, 0);

  await prisma.$transaction(async (tx) => {
    for (let i = 0; i < qualifiers.length; i++) {
      const q = qualifiers[i];
      const goldPoolNum = Math.floor(i / 4) + 1; // G1..G8
      await tx.championshipParticipant.update({
        where: { id: q.id },
        data: { qualifiedForGold: true, goldPoolCode: `G${goldPoolNum}` },
      });
    }

    await tx.championship.update({
      where: { id: championshipId },
      data: { phase: 'GOLD_POOLS', goldStartsAt: goldStart },
    });
  });

  for (const q of qualifiers) {
    await sendPushNotification(
      q.userId,
      `FELISITASYON! Ou Kalifye pou Gran Chanpyona Gold!`,
      `Ou pami 32 meyè jwè yo! Gran Chanpyona Gold lan ap demarre nan 2 jou.`,
      'COMPETITION'
    );
  }

  return { qualifiedCount: qualifiers.length, goldStartsAt: goldStart };
}

export async function runChampionshipReminderTick(): Promise<void> {
  const now = new Date();
  const in30Min = new Date(now.getTime() + 30 * 60 * 1000);
  const in5Min = new Date(now.getTime() + 5 * 60 * 1000);

  // 1. Rapèl 30 minit anvan lè fiks match la
  const matches30 = await prisma.championshipMatch.findMany({
    where: {
      status: 'SCHEDULED',
      reminded30m: false,
      scheduledAt: { gt: now, lte: in30Min },
    },
  });

  for (const m of matches30) {
    await prisma.championshipMatch.update({ where: { id: m.id }, data: { reminded30m: true } });
    await sendPushNotification(
      m.player1Id,
      'Rapèl Match Chanpyona Gold (30 minit)',
      'Prepare w! Match 1v1 ou a ap kòmanse nan 30 minit.',
      'COMPETITION'
    );
    await sendPushNotification(
      m.player2Id,
      'Rapèl Match Chanpyona Gold (30 minit)',
      'Prepare w! Match 1v1 ou a ap kòmanse nan 30 minit.',
      'COMPETITION'
    );
  }

  // 2. Rapèl 5 minit anvan lè fiks match la
  const matches5 = await prisma.championshipMatch.findMany({
    where: {
      status: 'SCHEDULED',
      reminded5m: false,
      scheduledAt: { gt: now, lte: in5Min },
    },
  });

  for (const m of matches5) {
    await prisma.championshipMatch.update({ where: { id: m.id }, data: { reminded5m: true } });
    await sendPushNotification(
      m.player1Id,
      'Dènye Rapèl! Match ou nan 5 minit',
      'Konekte nan sal Chanpyona Gold la kounye a pou evite fòfè!',
      'COMPETITION'
    );
    await sendPushNotification(
      m.player2Id,
      'Dènye Rapèl! Match ou nan 5 minit',
      'Konekte nan sal Chanpyona Gold la kounye a pou evite fòfè!',
      'COMPETITION'
    );
  }
}

export function startChampionshipScheduler(): void {
  setInterval(() => {
    runChampionshipReminderTick().catch(() => {});
  }, 60 * 1000);
}