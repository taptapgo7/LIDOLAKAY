import { PawnColor } from '@prisma/client';
import { prisma } from '../config/database';
import { env } from '../config/env';
import { AppError } from '../middlewares/error.middleware';
import { generateRoomCode } from '../utils/crypto.util';
import { ColorKey } from '../engine/board.constants';
import { gameManager } from '../engine/game.manager';

export async function listOpenMatches() {
  return prisma.match.findMany({
    where: { status: 'WAITING' },
    orderBy: { createdAt: 'desc' },
    include: {
      players: {
        include: {
          user: {
            select: { id: true, username: true, fullName: true, avatarUrl: true, level: true },
          },
        },
      },
    },
  });
}

export async function createMatchRoom(userId: string, maxPlayers: number, betAmount: number) {
  if (maxPlayers !== 2 && maxPlayers !== 4) {
    throw new AppError('Pati a dwe fèt pou 2 oswa 4 jwè sèlman');
  }

  const cleanBet = Number.isFinite(Number(betAmount)) ? Number(betAmount) : 0;
  betAmount = cleanBet;
  const isFreeMatch = cleanBet === 0;
  if (!isFreeMatch && (betAmount < env.minBetHtg || betAmount > env.maxBetHtg)) {
    throw new AppError(`Miz la dwe 0 HTG (Gratis) oswa ant ${env.minBetHtg} HTG ak ${env.maxBetHtg} HTG`);
  }

  if (!isFreeMatch) {
    const wallet = await prisma.wallet.findUnique({ where: { userId } });
    if (!wallet || Number(wallet.balance) < betAmount) {
      throw new AppError('Ou pa gen ase kòb sou bous ou pou paryaj sa a');
    }
  }

  const totalPot = isFreeMatch ? 0 : betAmount * maxPlayers;
  const platformFee = isFreeMatch ? 0 : Number((totalPot * env.commissionRate).toFixed(2));
  const winnerPayout = isFreeMatch ? 0 : Number((totalPot - platformFee).toFixed(2));
  const roomCode = generateRoomCode();

  const match = await prisma.$transaction(async (tx) => {
    if (!isFreeMatch) {
      await tx.wallet.update({
        where: { userId },
        data: {
          balance: { decrement: betAmount },
          lockedBalance: { increment: betAmount },
          totalWagered: { increment: betAmount },
        },
      });
    }

    const created = await tx.match.create({
      data: {
        roomCode,
        maxPlayers,
        betAmount: isFreeMatch ? 0 : betAmount,
        totalPot,
        platformFee,
        winnerPayout,
        status: 'WAITING',
        players: {
          create: {
            userId,
            color: 'RED',
            seatIndex: 0,
          },
        },
      },
      include: {
        players: {
          include: {
            user: { select: { id: true, username: true, fullName: true, avatarUrl: true, level: true } },
          },
        },
      },
    });

    if (!isFreeMatch) {
      await tx.transaction.create({
        data: {
          userId,
          type: 'BET_LOCK',
          method: 'SYSTEM',
          amount: betAmount,
          status: 'COMPLETED',
          matchId: created.id,
          adminNote: `Miz bloke pou pati #${roomCode}`,
        },
      });
    }

    return created;
  });

  await gameManager.registerOrSyncRoom(match.id);
  return match;
}

export async function joinMatchRoom(userId: string, roomCode: string) {
  const match = await prisma.match.findUnique({
    where: { roomCode: roomCode.trim().toUpperCase() },
    include: { players: true },
  });

  if (!match) {
    throw new AppError('Sal jwèt sa a pa egziste', 404);
  }

  const alreadyJoined = match.players.some((p) => p.userId === userId);
  if (alreadyJoined) {
    await gameManager.registerOrSyncRoom(match.id);
    return match;
  }

  if (match.status !== 'WAITING' || match.players.length >= match.maxPlayers) {
    throw new AppError('Sal jwèt sa a deja plen oswa li deja kòmanse');
  }

  const betAmount = Number(match.betAmount);
  const isFreeMatch = betAmount === 0;

  if (!isFreeMatch) {
    const wallet = await prisma.wallet.findUnique({ where: { userId } });
    if (!wallet || Number(wallet.balance) < betAmount) {
      throw new AppError('Ou pa gen ase kòb sou bous ou pou antre nan pati sa a');
    }
  }

  const usedColors = match.players.map((p) => p.color as ColorKey);
  const assignedColor = gameManager.getNextSeatColor(usedColors) as PawnColor;
  const seatIndex = match.players.length;

  const updatedMatch = await prisma.$transaction(async (tx) => {
    if (!isFreeMatch) {
      await tx.wallet.update({
        where: { userId },
        data: {
          balance: { decrement: betAmount },
          lockedBalance: { increment: betAmount },
          totalWagered: { increment: betAmount },
        },
      });
    }

    await tx.matchPlayer.create({
      data: {
        matchId: match.id,
        userId,
        color: assignedColor,
        seatIndex,
      },
    });

    if (!isFreeMatch) {
      await tx.transaction.create({
        data: {
          userId,
          type: 'BET_LOCK',
          method: 'SYSTEM',
          amount: betAmount,
          status: 'COMPLETED',
          matchId: match.id,
          adminNote: `Miz bloke pou pati #${match.roomCode}`,
        },
      });
    }

    return tx.match.findUnique({
      where: { id: match.id },
      include: {
        players: {
          include: {
            user: { select: { id: true, username: true, fullName: true, avatarUrl: true, level: true } },
          },
        },
      },
    });
  });

  await gameManager.registerOrSyncRoom(match.id);
  return updatedMatch;
}