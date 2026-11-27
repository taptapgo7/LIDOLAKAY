import { Response, NextFunction } from 'express';
import { AuthRequest } from '../middlewares/auth.middleware';
import { createMatchRoom, joinMatchRoom, listOpenMatches } from '../services/match.service';
import { prisma } from '../config/database';

export async function listMatchesController(_req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const matches = await listOpenMatches();
    res.json({ success: true, data: matches });
  } catch (err) {
    next(err);
  }
}

export async function createMatchController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const match = await createMatchRoom(
      req.user!.id,
      parseInt(req.body.maxPlayers, 10),
      parseFloat((req.body.betAmount ?? req.body.stakeAmount ?? 0))
    );
    res.status(201).json({ success: true, data: match });
  } catch (err) {
    next(err);
  }
}

export async function joinMatchController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const match = await joinMatchRoom(req.user!.id, String(req.params?.roomCode ?? req.body?.roomCode ?? '').trim().toUpperCase());
    res.json({ success: true, data: match });
  } catch (err) {
    next(err);
  }
}

export async function myMatchHistoryController(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const history = await prisma.matchPlayer.findMany({
      where: { userId: req.user!.id },
      orderBy: { joinedAt: 'desc' },
      take: 30,
      include: {
        match: {
          include: {
            players: {
              include: { user: { select: { username: true, avatarUrl: true } } },
            },
          },
        },
      },
    });
    res.json({ success: true, data: history });
  } catch (err) {
    next(err);
  }
}