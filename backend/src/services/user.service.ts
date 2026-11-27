import { prisma } from '../config/database';
import { AppError } from '../middlewares/error.middleware';
import { comparePin, hashPin } from '../utils/hash.util';

export async function getMyProfile(userId: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    include: {
      wallet: true,
      _count: { select: { referrals: true, wonMatches: true, matchPlayers: true } },
    },
  });
  if (!user) {
    throw new AppError('Itilizatè pa jwenn', 404);
  }
  const { pinHash: _removed, ...safeUser } = user;
  return safeUser;
}

export async function updateUserPreferences(
  userId: string,
  data: { fullName?: string; city?: string; avatarUrl?: string; boardTheme?: string; appTheme?: string; fcmToken?: string }
) {
  const updated = await prisma.user.update({
    where: { id: userId },
    data,
    include: { wallet: true },
  });
  const { pinHash: _removed, ...safeUser } = updated;
  return safeUser;
}

export async function changeUserPin(userId: string, oldPin: string, newPin: string) {
  if (!/^\d{4,6}$/.test(newPin)) {
    throw new AppError('Nouvo PIN nan dwe gen 4 a 6 chif');
  }

  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) {
    throw new AppError('Itilizatè pa jwenn', 404);
  }

  const ok = await comparePin(oldPin, user.pinHash);
  if (!ok) {
    throw new AppError('Ansyen kòd PIN nan pa kòrèk', 401);
  }

  const pinHash = await hashPin(newPin);
  await prisma.user.update({
    where: { id: userId },
    data: { pinHash },
  });
}

export async function deleteUserAccount(userId: string, pin: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    include: { wallet: true },
  });

  if (!user || !user.wallet) {
    throw new AppError('Kont pa jwenn', 404);
  }

  const ok = await comparePin(pin, user.pinHash);
  if (!ok) {
    throw new AppError('Kòd PIN nan pa kòrèk', 401);
  }

  if (Number(user.wallet.lockedBalance) > 0 || Number(user.wallet.balance) > 0) {
    throw new AppError('Ou dwe retire tout kòb ki sou bous ou anvan ou efase kont ou');
  }

  await prisma.user.update({
    where: { id: userId },
    data: {
      isDeleted: true,
      isActive: false,
      phone: `deleted_${Date.now()}_${user.phone}`,
      username: `deleted_${Date.now()}_${user.username}`,
    },
  });
}