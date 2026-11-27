import crypto from 'crypto';

export function secureRandomInt(min: number, max: number): number {
  return crypto.randomInt(min, max + 1);
}

export function generateRoomCode(): string {
  return crypto.randomBytes(3).toString('hex').toUpperCase();
}

export function generateReferralCode(username: string): string {
  const clean = username.replace(/[^a-zA-Z0-9]/g, '').toUpperCase().slice(0, 4).padEnd(4, 'X');
  const suffix = crypto.randomInt(1000, 9999);
  return `${clean}${suffix}`;
}