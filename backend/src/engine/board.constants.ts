export type ColorKey = 'RED' | 'BLUE' | 'YELLOW' | 'GREEN';

export const COLOR_ORDER: ColorKey[] = ['RED', 'BLUE', 'YELLOW', 'GREEN'];

export const COLOR_START_OFFSET: Record<ColorKey, number> = {
  RED: 0,
  BLUE: 13,
  YELLOW: 26,
  GREEN: 39,
};

export const SAFE_GLOBAL_TILES: number[] = [0, 8, 13, 21, 26, 34, 39, 47];

export const HOME_GOAL_POSITION = 56;
export const MAIN_TRACK_END = 50;

export function toGlobalTile(color: ColorKey, relativePos: number): number | null {
  if (relativePos < 0 || relativePos > MAIN_TRACK_END) {
    return null;
  }
  return (COLOR_START_OFFSET[color] + relativePos) % 52;
}

export function isSafeGlobalTile(globalTile: number): boolean {
  return SAFE_GLOBAL_TILES.includes(globalTile);
}