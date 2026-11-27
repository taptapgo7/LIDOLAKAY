import { prisma } from '../config/database';
import { AppError } from '../middlewares/error.middleware';

export const DEFAULT_CABINS = [
  {
    id: 'cabin-pap-01',
    name: 'Kabin Santral Lido Lakay',
    city: 'Pòtoprens',
    address: 'Delma 33, bò estasyon sèvis',
    hours: 'Len - Sam: 8:00 AM - 7:00 PM',
    isActive: true,
  },
  {
    id: 'cabin-cap-01',
    name: 'Pwen Sèvis Nò',
    city: 'Kap Ayisyen',
    address: 'Ri 18, Sant Vil',
    hours: 'Len - Sam: 8:30 AM - 6:00 PM',
    isActive: true,
  },
  {
    id: 'cabin-cay-01',
    name: 'Kabin Sid / Okay',
    city: 'Okay',
    address: 'Boulva Kat-Chemen',
    hours: 'Len - Sam: 8:30 AM - 6:00 PM',
    isActive: true,
  },
];

export async function listServiceCabins() {
  return DEFAULT_CABINS;
}

export async function adjustPlayerBalanceAtCabin(input: {
  identifier: string;
  action: 'CREDIT' | 'DEBIT';
  amount: number;
  cabinName?: string;
  note?: string;
}) {
  const cleanId = String(input.identifier || '').trim().toLowerCase().replace(/^@/, '');
  const amount = Number(input.amount);
  if (!cleanId) {
    throw new AppError('Antre non itilizatè, imèl, oswa telefòn jwè a', 400);
  }
  if (!Number.isFinite(amount) || amount <= 0) {
    throw new AppError('Montan HTG la dwe pi gran pase 0', 400);
  }

  const user = await prisma.user.findFirst({
    where: {
      isDeleted: false,
      OR: [{ username: cleanId }, { email: cleanId }, { phone: cleanId }],
    },
    include: { wallet: true },
  });

  if (!user) {
    throw new AppError('Jwè sa a pa jwenn', 404);
  }

  const result = await prisma.$transaction(async (tx) => {
    let wallet = await tx.wallet.findUnique({ where: { userId: user.id } });
    if (!wallet) {
      wallet = await tx.wallet.create({
        data: { userId: user.id, balance: 0, lockedBalance: 0 },
      });
    }

    const currentBal = Number(wallet.balance);
    if (input.action === 'DEBIT' && currentBal < amount) {
      throw new AppError('Balans HTG jwè a pa sifi pou retrè kabin sa a', 400);
    }

    const updatedWallet = await tx.wallet.update({
      where: { id: wallet.id },
      data:
        input.action === 'CREDIT'
          ? { balance: { increment: amount } }
          : { balance: { decrement: amount } },
    });

    const cabinLabel = (input.cabinName || 'Kabin Lido Lakay').trim();
    const txRecord = await tx.transaction.create({
      data: {
        userId: user.id,
        type: input.action === 'CREDIT' ? 'DEPOSIT' : 'WITHDRAWAL',
        method: 'SYSTEM',
        amount,
        status: 'COMPLETED',
        externalRef: `CABIN-${Date.now()}`,
        adminNote: input.note?.trim() || `${input.action === 'CREDIT' ? 'Depo Kabin' : 'Retrè Kabin'}: ${cabinLabel}`,
      },
    });

    return { wallet: updatedWallet, transaction: txRecord };
  });

  return {
    player: {
      id: user.id,
      fullName: user.fullName,
      username: user.username,
      phone: user.phone,
    },
    action: input.action,
    amount,
    newBalance: Number(result.wallet.balance),
    transactionId: result.transaction.id,
  };
}
