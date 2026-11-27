import { ColorKey, HOME_GOAL_POSITION, isSafeGlobalTile, toGlobalTile } from './board.constants';

export interface PawnState {
  id: number;
  position: number;
}

export interface PlayerGameState {
  userId: string;
  username: string;
  fullName: string;
  avatarUrl: string | null;
  color: ColorKey;
  seatIndex: number;
  pawns: PawnState[];
  strikes: number;
  isConnected: boolean;
  disconnectedAt: number | null;
}

export interface LegalMove {
  pawnId: number;
  dieValue: number;
  fromPosition: number;
  toPosition: number;
  isCapture: boolean;
  capturedTargets: Array<{ userId: string; color: ColorKey; pawnId: number }>;
  isExitBase: boolean;
  isGoal: boolean;
}

export function hasActivePawnOnBoard(player: PlayerGameState): boolean {
  return player.pawns.some((p) => p.position >= 0 && p.position < HOME_GOAL_POSITION);
}

export function countFinishedPawns(player: PlayerGameState): number {
  return player.pawns.filter((p) => p.position === HOME_GOAL_POSITION).length;
}

export function getSingleDieMoves(
  player: PlayerGameState,
  allPlayers: PlayerGameState[],
  dieValue: number
): LegalMove[] {
  const moves: LegalMove[] = [];

  for (const pawn of player.pawns) {
    if (pawn.position === HOME_GOAL_POSITION) {
      continue;
    }

    if (pawn.position === -1) {
      if (dieValue === 6) {
        const toPosition = 0;
        const globalTile = toGlobalTile(player.color, toPosition);
        const capturedTargets = findCapturableEnemies(player, allPlayers, globalTile);
        moves.push({
          pawnId: pawn.id,
          dieValue,
          fromPosition: -1,
          toPosition,
          isCapture: capturedTargets.length > 0,
          capturedTargets,
          isExitBase: true,
          isGoal: false,
        });
      }
      continue;
    }

    const toPosition = pawn.position + dieValue;
    if (toPosition > HOME_GOAL_POSITION) {
      continue;
    }

    const globalTile = toGlobalTile(player.color, toPosition);
    const capturedTargets = findCapturableEnemies(player, allPlayers, globalTile);

    moves.push({
      pawnId: pawn.id,
      dieValue,
      fromPosition: pawn.position,
      toPosition,
      isCapture: capturedTargets.length > 0,
      capturedTargets,
      isExitBase: false,
      isGoal: toPosition === HOME_GOAL_POSITION,
    });
  }

  return moves;
}

function findCapturableEnemies(
  currentPlayer: PlayerGameState,
  allPlayers: PlayerGameState[],
  targetGlobalTile: number | null
): Array<{ userId: string; color: ColorKey; pawnId: number }> {
  if (targetGlobalTile === null || isSafeGlobalTile(targetGlobalTile)) {
    return [];
  }

  const targets: Array<{ userId: string; color: ColorKey; pawnId: number }> = [];

  for (const enemy of allPlayers) {
    if (enemy.userId === currentPlayer.userId) {
      continue;
    }
    for (const enemyPawn of enemy.pawns) {
      const enemyGlobal = toGlobalTile(enemy.color, enemyPawn.position);
      if (enemyGlobal !== null && enemyGlobal === targetGlobalTile) {
        targets.push({
          userId: enemy.userId,
          color: enemy.color,
          pawnId: enemyPawn.id,
        });
      }
    }
  }

  return targets;
}

export function computeEnforcedLegalMoves(
  player: PlayerGameState,
  allPlayers: PlayerGameState[],
  remainingDice: number[]
): LegalMove[] {
  if (remainingDice.length === 0) {
    return [];
  }

  const sortedDice = [...remainingDice].sort((a, b) => b - a);
  const highestDie = sortedDice[0];

  let activeDie = highestDie;
  let candidateMoves = getSingleDieMoves(player, allPlayers, highestDie);

  if (candidateMoves.length === 0 && sortedDice.length > 1) {
    activeDie = sortedDice[1];
    candidateMoves = getSingleDieMoves(player, allPlayers, activeDie);
  }

  if (candidateMoves.length === 0) {
    return [];
  }

  const captureMoves = candidateMoves.filter((m) => m.isCapture);
  if (captureMoves.length > 0) {
    return captureMoves;
  }

  return candidateMoves;
}