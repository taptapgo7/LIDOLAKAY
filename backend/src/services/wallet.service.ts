import { PaymentMethod } from '@prisma/client';
import { prisma } from '../config/database';
import { env } from '../config/env';
import { AppError } from '../middlewares/error.middleware';
import { sendPushNotification } from './fcm.service';

export async function getWalletSummary(userId: string) {
  const wallet = await prisma.wallet.findUnique({ where: { userId } });
  if (!wallet) {
    throw new AppError('Bous pa jwenn', 404);
  }

  const transactions = await prisma.transaction.findMany({
    where: { userId },
    orderBy: { createdAt: 'desc' },
    take: 50,
  });

  const paymentAccounts = await prisma.paymentConfig.findMany({
    where: { isActive: true },
  });

  return { wallet, transactions, paymentAccounts };
}

export async function requestDeposit(input: {
  userId: string;
  method: 'MONCASH' | 'NATCASH';
  amount: number;
  externalRef: string;
  proofImageUrl?: string;
}) {
  if (input.amount < env.minBetHtg || input.amount > env.maxBetHtg) {
    throw new AppError(`Montan depo a dwe ant ${env.minBetHtg} HTG ak ${env.maxBetHtg} HTG`);
  }

  if (!input.externalRef || input.externalRef.trim().length < 4) {
    throw new AppError('Antre ID tranzaksyon MonCash/Natcash la');
  }

  const duplicateRef = await prisma.transaction.findFirst({
    where: {
      externalRef: input.externalRef.trim(),
      status: { in: ['PENDING', 'COMPLETED'] },
    },
  });

  if (duplicateRef) {
    throw new AppError('ID tranzaksyon sa a deja itilize');
  }

  return prisma.transaction.create({
    data: {
      userId: input.userId,
      type: 'DEPOSIT',
      method: input.method as PaymentMethod,
      amount: input.amount,
      status: 'PENDING',
      externalRef: input.externalRef.trim(),
      proofImageUrl: input.proofImageUrl || null,
    },
  });
}

export async function requestWithdrawal(input: {
  userId: string;
  method: 'MONCASH' | 'NATCASH';
  amount: number;
  targetPhone: string;
}) {
  const user = await prisma.user.findUnique({
    where: { id: input.userId },
    include: { wallet: true },
  });

  if (!user || !user.wallet) {
    throw new AppError('Kont pa jwenn', 404);
  }

  if (user.kycStatus !== 'APPROVED') {
    throw new AppError('Ou dwe verifye idantite w (KYC) anvan ou fè retrè kòb', 403);
  }

  if (input.amount < env.minBetHtg || input.amount > env.maxBetHtg) {
    throw new AppError(`Montan retrè a dwe ant ${env.minBetHtg} HTG ak ${env.maxBetHtg} HTG`);
  }

  if (Number(user.wallet.balance) < input.amount) {
    throw new AppError('Ou pa gen ase kòb disponib sou bous ou');
  }

  return prisma.$transaction(async (tx) => {
    await tx.wallet.update({
      where: { userId: input.userId },
      data: {
        balance: { decrement: input.amount },
        lockedBalance: { increment: input.amount },
      },
    });

    return tx.transaction.create({
      data: {
        userId: input.userId,
        type: 'WITHDRAWAL',
        method: input.method as PaymentMethod,
        amount: input.amount,
        status: 'PENDING',
        targetPhone: input.targetPhone.trim(),
      },
    });
  });
}

export async function processDepositApproval(transactionId: string, approved: boolean, adminNote?: string) {
  const txRecord = await prisma.transaction.findUnique({ where: { id: transactionId } });
  if (!txRecord || txRecord.type !== 'DEPOSIT' || txRecord.status !== 'PENDING') {
    throw new AppError('Tranzaksyon depo sa a pa valid oswa li deja trete');
  }

  const updated = await prisma.$transaction(async (tx) => {
    const res = await tx.transaction.update({
      where: { id: transactionId },
      data: {
        status: approved ? 'COMPLETED' : 'REJECTED',
        adminNote: adminNote || null,
      },
    });

    if (approved) {
      await tx.wallet.update({
        where: { userId: txRecord.userId },
        data: {
          balance: { increment: txRecord.amount },
        },
      });
    }

    return res;
  });

  await sendPushNotification(
    txRecord.userId,
    approved ? 'Depo Valide' : 'Depo Refize',
    approved
      ? `Bous ou kredite ak ${txRecord.amount} HTG via ${txRecord.method}.`
      : `Depo ${txRecord.amount} HTG la refize: ${adminNote || 'Tranzaksyon pa jwenn'}.`,
    'WALLET'
  );

  return updated;
}

export async function processWithdrawalApproval(transactionId: string, approved: boolean, externalRef?: string, adminNote?: string) {
  const txRecord = await prisma.transaction.findUnique({ where: { id: transactionId } });
  if (!txRecord || txRecord.type !== 'WITHDRAWAL' || txRecord.status !== 'PENDING') {
    throw new AppError('Tranzaksyon retrè sa a pa valid oswa li deja trete');
  }

  const updated = await prisma.$transaction(async (tx) => {
    const res = await tx.transaction.update({
      where: { id: transactionId },
      data: {
        status: approved ? 'COMPLETED' : 'REJECTED',
        externalRef: externalRef || txRecord.externalRef,
        adminNote: adminNote || null,
      },
    });

    if (approved) {
      await tx.wallet.update({
        where: { userId: txRecord.userId },
        data: {
          lockedBalance: { decrement: txRecord.amount },
        },
      });
    } else {
      await tx.wallet.update({
        where: { userId: txRecord.userId },
        data: {
          lockedBalance: { decrement: txRecord.amount },
          balance: { increment: txRecord.amount },
        },
      });
    }

    return res;
  });

  await sendPushNotification(
    txRecord.userId,
    approved ? 'Retrè Peye' : 'Retrè Refize',
    approved
      ? `Nou voye ${txRecord.amount} HTG sou ${txRecord.method} (${txRecord.targetPhone}).`
      : `Demann retrè ${txRecord.amount} HTG la refize e kòb la retounen sou bous ou.`,
    'WALLET'
  );

  return updated;
}