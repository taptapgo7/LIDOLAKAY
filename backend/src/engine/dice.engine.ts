import { secureRandomInt } from '../utils/crypto.util';

export interface DiceRollResult {
  die1: number;
  die2: number;
  remainingDice: number[];
  isDouble: boolean;
}

export function rollTwoDice(): DiceRollResult {
  const die1 = secureRandomInt(1, 6);
  const die2 = secureRandomInt(1, 6);
  const sorted = [die1, die2].sort((a, b) => b - a);
  return {
    die1,
    die2,
    remainingDice: sorted,
    isDouble: die1 === die2,
  };
}