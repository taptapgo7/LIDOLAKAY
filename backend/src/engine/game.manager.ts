import { Server } from 'socket.io';
import { prisma } from '../config/database';
import { env } from '../config/env';
import { COLOR_ORDER, ColorKey, HOME_GOAL_POSITION } from './board.constants';
import { rollTwoDice } from './dice.engine';
import {
  computeEnforcedLegalMoves,
  countFinishedPawns,
  hasActivePawnOnBoard,
  LegalMove,
  PlayerGameState,
} from './rules.engine';

export interface ActiveRoomState {
  matchId: string;
  roomCode: string;
  maxPlayers: number;
  betAmount: number;
  totalPot: number;
  platformFee: number;
  winnerPayout: number;
  status: 'WAITING' | 'IN_PROGRESS' | 'COMPLETED';
  players: PlayerGameState[];
  currentTurnIndex: number;
  dice: [number, number];
  remainingDice: number[];
  legalMoves: LegalMove[];
  turnDeadline: number;
  winnerId: string | null;
  lastEventMessage: string;
  turnTimer?: NodeJS.Timeout;
  disconnectTimers: Map<string, NodeJS.Timeout>;
}

class GameManager {
  private rooms = new Map<string, ActiveRoomState>();
  private io: Server | null = null;

  public attachServer(io: Server): void {
    this.io = io;
  }

  public getRoom(roomCode: string): ActiveRoomState | undefined {
    return this.rooms.get(roomCode);
  }

  public serializeRoom(room: ActiveRoomState) {
    return {
      matchId: room.matchId,
      roomCode: room.roomCode,
      maxPlayers: room.maxPlayers,
      betAmount: room.betAmount,
      totalPot: room.totalPot,
      platformFee: room.platformFee,
      winnerPayout: room.winnerPayout,
      status: room.status,
      players: room.players,
      currentTurnIndex: room.currentTurnIndex,
      currentTurnUserId: room.players[room.currentTurnIndex]?.userId || null,
      dice: room.dice,
      remainingDice: room.remainingDice,
      legalMoves: room.legalMoves,
      turnDeadline: room.turnDeadline,
      winnerId: room.winnerId,
      lastEventMessage: room.lastEventMessage,
    };
  }

  public async registerOrSyncRoomByCode(roomCode: string): Promise<ActiveRoomState | null> {
    const cleanCode = String(roomCode || '').trim().toUpperCase();
    if (!cleanCode) return null;
    const match = await prisma.match.findUnique({ where: { roomCode: cleanCode }, select: { id: true } });
    if (!match) return null;
    return this.registerOrSyncRoom(match.id);
  }

  public async registerOrSyncRoom(matchId: string): Promise<ActiveRoomState | null> {
    const match = await prisma.match.findUnique({
      where: { id: matchId },
      include: {
        players: {
          orderBy: { seatIndex: 'asc' },
          include: {
            user: {
              select: { id: true, username: true, fullName: true, avatarUrl: true },
            },
          },
        },
      },
    });

    if (!match) {
      return null;
    }

    let room = this.rooms.get(match.roomCode);

    if (!room) {
      room = {
        matchId: match.id,
        roomCode: match.roomCode,
        maxPlayers: match.maxPlayers,
        betAmount: Number(match.betAmount),
        totalPot: Number(match.totalPot),
        platformFee: Number(match.platformFee),
        winnerPayout: Number(match.winnerPayout),
        status: match.status === 'IN_PROGRESS' ? 'IN_PROGRESS' : 'WAITING',
        players: [],
        currentTurnIndex: 0,
        dice: [0, 0],
        remainingDice: [],
        legalMoves: [],
        turnDeadline: 0,
        winnerId: match.winnerId,
        lastEventMessage: 'Ap tann lòt jwè yo...',
        disconnectTimers: new Map(),
      };
      this.rooms.set(match.roomCode, room);
    }

    room.players = match.players.map((mp) => {
      const existing = room!.players.find((p) => p.userId === mp.userId);
      if (existing) {
        return existing;
      }
      return {
        userId: mp.user.id,
        username: mp.user.username,
        fullName: mp.user.fullName,
        avatarUrl: mp.user.avatarUrl,
        color: mp.color as ColorKey,
        seatIndex: mp.seatIndex,
        pawns: [
          { id: 0, position: -1 },
          { id: 1, position: -1 },
          { id: 2, position: -1 },
          { id: 3, position: -1 },
        ],
        strikes: 0,
        isConnected: true,
        disconnectedAt: null,
      };
    });

    if (room.players.length === room.maxPlayers && room.status === 'WAITING') {
      await this.startMatch(room);
    } else {
      this.broadcastRoomState(room);
    }

    return room;
  }

  private async startMatch(room: ActiveRoomState): Promise<void> {
    room.status = 'IN_PROGRESS';
    room.currentTurnIndex = 0;
    room.lastEventMessage = 'Pati a kòmanse!';

    await prisma.match.update({
      where: { id: room.matchId },
      data: { status: 'IN_PROGRESS', startedAt: new Date() },
    });

    await this.beginPlayerTurn(room);
  }

  private async beginPlayerTurn(room: ActiveRoomState): Promise<void> {
    if (room.status !== 'IN_PROGRESS') {
      return;
    }

    if (room.turnTimer) {
      clearTimeout(room.turnTimer);
    }

    const currentPlayer = room.players[room.currentTurnIndex];
    if (!currentPlayer) {
      return;
    }

    const hadNoActivePawns = !hasActivePawnOnBoard(currentPlayer);
    const roll = rollTwoDice();

    room.dice = [roll.die1, roll.die2];
    room.remainingDice = [...roll.remainingDice];
    room.lastEventMessage = `${currentPlayer.username} lanse ${roll.die1} / ${roll.die2}`;

    if (hadNoActivePawns && room.remainingDice.includes(6)) {
      const firstBasePawn = currentPlayer.pawns.find((p) => p.position === -1);
      if (firstBasePawn) {
        if (roll.die1 === 6 && roll.die2 === 6) {
          firstBasePawn.position = 0;
          room.remainingDice = [6];
          room.lastEventMessage = `${currentPlayer.username} tire 6/6: premye pyon an sòti otomatikman, chwazi pou dezyèm 6 la`;
        } else {
          const otherDie = room.remainingDice.find((d) => d !== 6) || 0;
          firstBasePawn.position = otherDie;
          room.remainingDice = [];
          room.lastEventMessage = `${currentPlayer.username} tire ${roll.die1}/${roll.die2}: pyon an sòti epi avanse otomatikman`;
          this.broadcastRoomState(room);
          setTimeout(() => {
            this.advanceToNextTurn(room, false);
          }, 1200);
          return;
        }
      }
    }

    room.legalMoves = computeEnforcedLegalMoves(currentPlayer, room.players, room.remainingDice);

    if (room.legalMoves.length === 0) {
      room.lastEventMessage = `${currentPlayer.username} tire ${roll.die1}/${roll.die2} - Pa gen kou legal`;
      this.broadcastRoomState(room);
      setTimeout(() => {
        const earnedBonus = roll.isDouble && room.remainingDice.includes(6);
        this.advanceToNextTurn(room, earnedBonus);
      }, 1300);
      return;
    }

    room.turnDeadline = Date.now() + env.turnTimeoutSeconds * 1000;
    this.broadcastRoomState(room);

    room.turnTimer = setTimeout(() => {
      this.handleTurnTimeout(room);
    }, env.turnTimeoutSeconds * 1000);
  }

  public async handlePlayerMove(roomCode: string, userId: string, pawnId: number, dieValue?: number): Promise<{ ok: boolean; error?: string }> {
    const room = this.rooms.get(roomCode);
    if (!room || room.status !== 'IN_PROGRESS') {
      return { ok: false, error: 'Pati a pa aktif' };
    }

    const currentPlayer = room.players[room.currentTurnIndex];
    if (!currentPlayer || currentPlayer.userId !== userId) {
      return { ok: false, error: 'Se pa tou pa ou' };
    }

    const chosenMove = room.legalMoves.find(
      (m) => m.pawnId === pawnId && (dieValue === undefined || m.dieValue === dieValue)
    );

    if (!chosenMove) {
      return { ok: false, error: 'Mouvman sa a pa otorize (verifye règ pi gwo zo oswa manje obligatwa)' };
    }

    await this.executeMove(room, currentPlayer, chosenMove, false);
    return { ok: true };
  }

  private async handleTurnTimeout(room: ActiveRoomState): Promise<void> {
    if (room.status !== 'IN_PROGRESS') {
      return;
    }

    const currentPlayer = room.players[room.currentTurnIndex];
    if (!currentPlayer) {
      return;
    }

    currentPlayer.strikes += 1;

    if (currentPlayer.strikes >= 3) {
      const remainingOpponents = room.players.filter((p) => p.userId !== currentPlayer.userId);
      if (remainingOpponents.length === 1) {
        await this.finishMatch(room, remainingOpponents[0].userId, `${currentPlayer.username} elimine (3 fwa san jwe)`);
        return;
      }
    }

    if (room.legalMoves.length > 0) {
      const autoMove = room.legalMoves[0];
      await this.executeMove(room, currentPlayer, autoMove, true);
    } else {
      await this.advanceToNextTurn(room, false);
    }
  }

  private async executeMove(room: ActiveRoomState, player: PlayerGameState, move: LegalMove, isAutoTimeout: boolean): Promise<void> {
    if (room.turnTimer) {
      clearTimeout(room.turnTimer);
    }

    const pawn = player.pawns.find((p) => p.id === move.pawnId);
    if (!pawn) {
      return;
    }

    pawn.position = move.toPosition;

    let capturedAny = false;
    if (move.isCapture && move.capturedTargets.length > 0) {
      capturedAny = true;
      for (const target of move.capturedTargets) {
        const enemyPlayer = room.players.find((p) => p.userId === target.userId);
        const enemyPawn = enemyPlayer?.pawns.find((ep) => ep.id === target.pawnId);
        if (enemyPawn) {
          enemyPawn.position = -1;
        }
      }
    }

    const usedIndex = room.remainingDice.indexOf(move.dieValue);
    if (usedIndex !== -1) {
      room.remainingDice.splice(usedIndex, 1);
    }

    if (capturedAny) {
      room.lastEventMessage = `${player.username} manje yon pyon advèsè!`;
    } else if (isAutoTimeout) {
      room.lastEventMessage = `Tan fini: sistèm nan deplase pyon ${player.username} (${player.strikes}/3)`;
    } else {
      room.lastEventMessage = `${player.username} jwe ${move.dieValue}`;
    }

    if (countFinishedPawns(player) === 4) {
      await this.finishMatch(room, player.userId, `${player.username} genyen pati a!`);
      return;
    }

    if (room.remainingDice.length > 0) {
      room.legalMoves = computeEnforcedLegalMoves(player, room.players, room.remainingDice);
      if (room.legalMoves.length > 0) {
        room.turnDeadline = Date.now() + env.turnTimeoutSeconds * 1000;
        this.broadcastRoomState(room);
        room.turnTimer = setTimeout(() => {
          this.handleTurnTimeout(room);
        }, env.turnTimeoutSeconds * 1000);
        return;
      }
    }

    const earnedBonusRoll = room.dice[0] === 6 && room.dice[1] === 6;
    await this.advanceToNextTurn(room, earnedBonusRoll || capturedAny);
  }

  private async advanceToNextTurn(room: ActiveRoomState, bonusTurn: boolean): Promise<void> {
    if (room.status !== 'IN_PROGRESS') {
      return;
    }

    if (!bonusTurn) {
      room.currentTurnIndex = (room.currentTurnIndex + 1) % room.players.length;
    }

    await this.beginPlayerTurn(room);
  }

  public handlePlayerDisconnect(roomCode: string, userId: string): void {
    const room = this.rooms.get(roomCode);
    if (!room || room.status !== 'IN_PROGRESS') {
      return;
    }

    const player = room.players.find((p) => p.userId === userId);
    if (!player) {
      return;
    }

    player.isConnected = false;
    player.disconnectedAt = Date.now();
    this.broadcastRoomState(room);

    const timer = setTimeout(async () => {
      if (room.status !== 'IN_PROGRESS' || player.isConnected) {
        return;
      }
      const opponents = room.players.filter((p) => p.userId !== userId && p.isConnected);
      if (opponents.length >= 1) {
        await this.finishMatch(room, opponents[0].userId, `${player.username} dekonekte twò lontan (fòfè)`);
      }
    }, env.reconnectTimeoutSeconds * 1000);

    room.disconnectTimers.set(userId, timer);
  }

  public handlePlayerReconnect(roomCode: string, userId: string): void {
    const room = this.rooms.get(roomCode);
    if (!room) {
      return;
    }

    const player = room.players.find((p) => p.userId === userId);
    if (!player) {
      return;
    }

    player.isConnected = true;
    player.disconnectedAt = null;
    const existingTimer = room.disconnectTimers.get(userId);
    if (existingTimer) {
      clearTimeout(existingTimer);
      room.disconnectTimers.delete(userId);
    }

    this.broadcastRoomState(room);
  }

  private async finishMatch(room: ActiveRoomState, winnerId: string, reason: string): Promise<void> {
    if (room.status === 'COMPLETED') {
      return;
    }

    room.status = 'COMPLETED';
    room.winnerId = winnerId;
    room.legalMoves = [];
    room.lastEventMessage = reason;

    if (room.turnTimer) {
      clearTimeout(room.turnTimer);
    }
    for (const timer of room.disconnectTimers.values()) {
      clearTimeout(timer);
    }
    room.disconnectTimers.clear();

    const isFreeMatch = Number(room.betAmount) === 0;
    // Pati gratis bay ti pwen nivo (+15 XP gayan / +5 XP pèdan)
    // Pati pou lajan bay gwo pwen nivo (+50 XP + 10% miz la pou gayan / +15 XP pèdan)
    const winnerXpGain = isFreeMatch ? 15 : 50 + Math.round(Number(room.betAmount) * 0.1);
    const loserXpGain = isFreeMatch ? 5 : 15;

    await prisma.$transaction(async (tx) => {
      await tx.match.update({
        where: { id: room.matchId },
        data: {
          status: 'COMPLETED',
          winnerId,
          endedAt: new Date(),
        },
      });

      await tx.matchPlayer.updateMany({
        where: { matchId: room.matchId, userId: winnerId },
        data: { isWinner: true },
      });

      for (const p of room.players) {
        const isWinner = p.userId === winnerId;
        const xpGain = isWinner ? winnerXpGain : loserXpGain;

        const u = await tx.user.findUnique({ where: { id: p.userId }, select: { xp: true } });
        const nextXp = (u?.xp || 0) + xpGain;
        let nextLevel = nextXp <= 0 ? 0 : 1;
        while (nextLevel > 0 && 150 * nextLevel + 50 * nextLevel * nextLevel <= nextXp) { nextLevel += 1; }

        await tx.user.update({
          where: { id: p.userId },
          data: {
            xp: nextXp,
            level: nextLevel,
            ...(isWinner ? { wins: { increment: 1 } } : { losses: { increment: 1 } }),
          },
        });

        if (!isFreeMatch) {
          await tx.wallet.update({
            where: { userId: p.userId },
            data: {
              lockedBalance: { decrement: room.betAmount },
            },
          });
        }
      }

      if (!isFreeMatch && room.winnerPayout > 0) {
        await tx.wallet.update({
          where: { userId: winnerId },
          data: {
            balance: { increment: room.winnerPayout },
            totalWon: { increment: room.winnerPayout },
          },
        });

        await tx.transaction.create({
          data: {
            userId: winnerId,
            type: 'BET_WIN',
            method: 'SYSTEM',
            amount: room.winnerPayout,
            status: 'COMPLETED',
            matchId: room.matchId,
            adminNote: `Genyen pati #${room.roomCode}`,
          },
        });
      }
    });

    this.broadcastRoomState(room);
  }

  public getNextSeatColor(usedColors: ColorKey[]): ColorKey {
    return COLOR_ORDER.find((c) => !usedColors.includes(c)) || 'RED';
  }

  private broadcastRoomState(room: ActiveRoomState): void {
    if (!this.io) {
      return;
    }
    this.io.to(`match:${room.roomCode}`).emit('game:state', this.serializeRoom(room));
  }
}

export const gameManager = new GameManager();