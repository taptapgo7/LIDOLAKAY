import crypto from 'crypto';
import { PrismaClient, AgentPlanTier, AgentStatus, AgentTxStatus, AgentTxType } from '@prisma/client';

const prisma = new PrismaClient();

export const DAILY_PLAYER_WITHDRAWAL_LIMIT_HTG = 100_000;
export const OTP_TTL_SECONDS = 180;
export const OTP_MAX_ATTEMPTS = 3;
export const PIN_PROMPT_TTL_SECONDS = 120;

export interface FeeBracket {
  minHtg: number;
  maxHtg: number;
  feeHtg: number;
}

export const WITHDRAWAL_FEE_TABLE: FeeBracket[] = [
  { minHtg: 1_000, maxHtg: 1_999, feeHtg: 70 },
  { minHtg: 2_000, maxHtg: 3_999, feeHtg: 125 },
  { minHtg: 4_000, maxHtg: 8_999, feeHtg: 200 },
  { minHtg: 9_000, maxHtg: 11_999, feeHtg: 295 },
  { minHtg: 12_000, maxHtg: 19_999, feeHtg: 390 },
  { minHtg: 20_000, maxHtg: 39_999, feeHtg: 675 },
  { minHtg: 40_000, maxHtg: 59_999, feeHtg: 1_080 },
  { minHtg: 60_000, maxHtg: 74_999, feeHtg: 1_500 },
  { minHtg: 75_000, maxHtg: 100_000, feeHtg: 1_800 },
];

export const DEFAULT_PLANS: Record<
  AgentPlanTier,
  {
    labelHt: string;
    totalCapacityHtg: number;
    initialAppBalanceHtg: number;
    initialCashBoxHtg: number;
    maxAppBalanceHtg: number;
    maxWithdrawalPerTxHtg: number;
  }
> = {
  BRONZE: {
    labelHt: 'Bwonz',
    totalCapacityHtg: 50_000,
    initialAppBalanceHtg: 25_000,
    initialCashBoxHtg: 25_000,
    maxAppBalanceHtg: 50_000,
    maxWithdrawalPerTxHtg: 25_000,
  },
  SILVER: {
    labelHt: 'Silver',
    totalCapacityHtg: 120_000,
    initialAppBalanceHtg: 60_000,
    initialCashBoxHtg: 60_000,
    maxAppBalanceHtg: 120_000,
    maxWithdrawalPerTxHtg: 60_000,
  },
  GOLD: {
    labelHt: 'Gold',
    totalCapacityHtg: 250_000,
    initialAppBalanceHtg: 125_000,
    initialCashBoxHtg: 125_000,
    maxAppBalanceHtg: 250_000,
    maxWithdrawalPerTxHtg: 125_000,
  },
  PLATINUM: {
    labelHt: 'Platinum',
    totalCapacityHtg: 500_000,
    initialAppBalanceHtg: 250_000,
    initialCashBoxHtg: 250_000,
    maxAppBalanceHtg: 500_000,
    maxWithdrawalPerTxHtg: 250_000,
  },
};

export function getWithdrawalFeeHtg(amountHtg: number): number {
  const bracket = WITHDRAWAL_FEE_TABLE.find(
    (b) => amountHtg >= b.minHtg && amountHtg <= b.maxHtg
  );
  if (!bracket) {
    throw new Error('Montan retrè a dwe ant 1,000 HTG ak 100,000 HTG.');
  }
  return bracket.feeHtg;
}

export function splitWithdrawalFee(feeHtg: number): {
  systemShareHtg: number;
  agentCommissionHtg: number;
} {
  if (feeHtg === 70) {
    return { systemShareHtg: 40, agentCommissionHtg: 30 };
  }
  const systemShareHtg = Math.round((feeHtg * 40) / 70);
  const agentCommissionHtg = feeHtg - systemShareHtg;
  return { systemShareHtg, agentCommissionHtg };
}

function hashCode(value: string): string {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function generateSixDigitOtp(): string {
  return crypto.randomInt(100_000, 1_000_000).toString();
}

function generateTxRef(prefix: 'DEP' | 'RET'): string {
  const rand = crypto.randomBytes(3).toString('hex').toUpperCase();
  return `LL-${prefix}-${Date.now()}-${rand}`;
}

export class AgentService {
  private async getValidatedAgent(agentUserId: string) {
    const agent = await prisma.agentProfile.findUnique({
      where: { userId: agentUserId },
      include: { plan: true },
    });

    if (!agent) {
      throw new Error('Kont ajan otorize sa a pa egziste.');
    }
    if (agent.status !== AgentStatus.ACTIVE) {
      throw new Error('Kont ajan ou pa aktif kounye a.');
    }
    if (new Date() > agent.legalDocExpiresAt) {
      await prisma.agentProfile.update({
        where: { id: agent.id },
        data: { status: AgentStatus.EXPIRED_DOC },
      });
      throw new Error('Pyès legal ajan an ekspire. Kontakte administrasyon Lido Lakay.');
    }

    const planSpec = DEFAULT_PLANS[agent.planTier];
    const maxAppBalanceHtg = agent.plan?.maxAppBalanceHtg ?? planSpec.maxAppBalanceHtg;
    const maxWithdrawalPerTxHtg =
      agent.plan?.maxWithdrawalPerTxHtg ?? planSpec.maxWithdrawalPerTxHtg;

    return { agent, maxAppBalanceHtg, maxWithdrawalPerTxHtg };
  }

  private async findPlayerByHandleOrEmail(identifier: string) {
    const clean = identifier.trim();
    const normalizedHandle = clean.startsWith('@') ? clean.slice(1).toLowerCase() : clean.toLowerCase();

    const player = await (prisma as any).user.findFirst({
      where: {
        OR: [
          { email: { equals: clean.toLowerCase(), mode: 'insensitive' } },
          { username: { equals: normalizedHandle, mode: 'insensitive' } },
        ],
      },
      include: { wallet: true },
    });

    if (!player) {
      throw new Error('Nou pa jwenn okenn jwè ki anrejistre ak @username oswa imèl sa a.');
    }
    return player;
  }

  async initiateDeposit(params: {
    agentUserId: string;
    playerIdentifier: string;
    amountHtg: number;
    idempotencyKey: string;
  }) {
    const { agentUserId, playerIdentifier, amountHtg, idempotencyKey } = params;
    if (!Number.isInteger(amountHtg) || amountHtg <= 0) {
      throw new Error('Montan depo a dwe yon nonb antye pozitif an HTG.');
    }

    const existing = await prisma.agentTransaction.findUnique({
      where: { idempotencyKey },
    });
    if (existing) return existing;

    const { agent } = await this.getValidatedAgent(agentUserId);
    const player = await this.findPlayerByHandleOrEmail(playerIdentifier);

    if (agent.appBalanceHtg < amountHtg) {
      throw new Error(
        `Balans sou aplikasyon ajan an (${agent.appBalanceHtg} HTG) pa sifi pou fè depo ${amountHtg} HTG.`
      );
    }

    const otpCode = generateSixDigitOtp();
    const now = new Date();
    const otpExpiresAt = new Date(now.getTime() + OTP_TTL_SECONDS * 1000);

    const tx = await prisma.agentTransaction.create({
      data: {
        referenceCode: generateTxRef('DEP'),
        idempotencyKey,
        agentId: agent.id,
        playerUserId: player.id,
        playerUsername: player.username ?? null,
        playerEmail: player.email ?? null,
        type: AgentTxType.DEPOSIT,
        status: AgentTxStatus.PENDING_OTP,
        amountHtg,
        feeHtg: 0,
        totalPlayerDebitHtg: amountHtg,
        systemShareHtg: 0,
        agentCommissionHtg: 0,
        appBalanceBeforeHtg: agent.appBalanceHtg,
        appBalanceAfterHtg: agent.appBalanceHtg,
        cashBoxBeforeHtg: agent.cashBoxBalanceHtg,
        cashBoxAfterHtg: agent.cashBoxBalanceHtg,
        otpCodeHash: hashCode(otpCode),
        otpExpiresAt,
      },
    });

    return {
      transactionId: tx.id,
      referenceCode: tx.referenceCode,
      playerName: player.fullName ?? player.username ?? player.email,
      amountHtg,
      feeHtg: 0,
      expiresAt: otpExpiresAt,
      closePageOnExpire: true,
      _deliveryOtpForChannel: otpCode,
    };
  }

  async confirmDepositWithOtp(params: {
    agentUserId: string;
    transactionId: string;
    otpCode: string;
  }) {
    const { agentUserId, transactionId, otpCode } = params;
    const { agent } = await this.getValidatedAgent(agentUserId);

    const tx = await prisma.agentTransaction.findUnique({
      where: { id: transactionId },
    });

    if (!tx || tx.agentId !== agent.id || tx.type !== AgentTxType.DEPOSIT) {
      throw new Error('Tranzaksyon depo a pa jwenn.');
    }
    if (tx.status === AgentTxStatus.COMPLETED) {
      return { status: 'COMPLETED', referenceCode: tx.referenceCode };
    }
    if (tx.status !== AgentTxStatus.PENDING_OTP || !tx.otpExpiresAt) {
      throw new Error('Tranzaksyon sa a pa an atant OTP ankò.');
    }

    const now = new Date();
    if (now > tx.otpExpiresAt) {
      await prisma.agentTransaction.update({
        where: { id: tx.id },
        data: { status: AgentTxStatus.EXPIRED },
      });
      return {
        status: 'EXPIRED',
        closePageOnExpire: true,
        message: 'Kòd OTP a ekspire. Paj la ap fèmen — tanpri rekòmanse pwosesis depo a.',
      };
    }

    if (hashCode(otpCode.trim()) !== tx.otpCodeHash) {
      const nextAttempts = tx.otpAttempts + 1;
      const shouldExpire = nextAttempts >= OTP_MAX_ATTEMPTS;
      await prisma.agentTransaction.update({
        where: { id: tx.id },
        data: {
          otpAttempts: nextAttempts,
          status: shouldExpire ? AgentTxStatus.EXPIRED : AgentTxStatus.PENDING_OTP,
        },
      });
      return {
        status: shouldExpire ? 'EXPIRED' : 'INVALID_OTP',
        closePageOnExpire: shouldExpire,
        message: shouldExpire
          ? 'Twòp tantativ OTP ki pa bon. Paj la ap fèmen pou w rekòmanse.'
          : 'Kòd OTP 6 chif la pa bon. Eseye ankò.',
      };
    }

    return prisma.$transaction(async (db) => {
      const freshAgent = await db.agentProfile.findUniqueOrThrow({
        where: { id: agent.id },
      });
      if (freshAgent.appBalanceHtg < tx.amountHtg) {
        throw new Error('Balans aplikasyon ajan an pa sifi ankò.');
      }

      const nextAppBalance = freshAgent.appBalanceHtg - tx.amountHtg;
      const nextCashBox = freshAgent.cashBoxBalanceHtg + tx.amountHtg;

      await db.agentProfile.update({
        where: { id: freshAgent.id },
        data: {
          appBalanceHtg: nextAppBalance,
          cashBoxBalanceHtg: nextCashBox,
        },
      });

      await (db as any).wallet.update({
        where: { userId: tx.playerUserId },
        data: {
          balanceHtg: { increment: tx.amountHtg },
        },
      });

      const updatedTx = await db.agentTransaction.update({
        where: { id: tx.id },
        data: {
          status: AgentTxStatus.COMPLETED,
          appBalanceBeforeHtg: freshAgent.appBalanceHtg,
          appBalanceAfterHtg: nextAppBalance,
          cashBoxBeforeHtg: freshAgent.cashBoxBalanceHtg,
          cashBoxAfterHtg: nextCashBox,
          otpCodeHash: null,
          completedAt: new Date(),
        },
      });

      return {
        status: 'COMPLETED',
        referenceCode: updatedTx.referenceCode,
        agentCode: freshAgent.agentCode,
        agentName: freshAgent.displayName,
        amountHtg: tx.amountHtg,
        appBalanceHtg: nextAppBalance,
        cashBoxBalanceHtg: nextCashBox,
      };
    });
  }

  async initiateWithdrawal(params: {
    agentUserId: string;
    playerIdentifier: string;
    amountHtg: number;
    idempotencyKey: string;
  }) {
    const { agentUserId, playerIdentifier, amountHtg, idempotencyKey } = params;
    if (!Number.isInteger(amountHtg) || amountHtg <= 0) {
      throw new Error('Montan retrè a dwe yon nonb antye pozitif an HTG.');
    }

    const existing = await prisma.agentTransaction.findUnique({
      where: { idempotencyKey },
    });
    if (existing) return existing;

    const { agent, maxAppBalanceHtg, maxWithdrawalPerTxHtg } =
      await this.getValidatedAgent(agentUserId);
    const player = await this.findPlayerByHandleOrEmail(playerIdentifier);

    const effectiveMaxPerTx = Math.min(maxWithdrawalPerTxHtg, agent.cashBoxBalanceHtg);
    if (amountHtg > maxWithdrawalPerTxHtg) {
      throw new Error(
        `Plan ${agent.planTier} la limite retrè a ${maxWithdrawalPerTxHtg.toLocaleString('en-US')} HTG pa tranzaksyon.`
      );
    }
    if (amountHtg > effectiveMaxPerTx) {
      throw new Error(
        `Kès kabin nan gen ${agent.cashBoxBalanceHtg.toLocaleString('en-US')} HTG disponib pou retrè kounye a.`
      );
    }

    const feeHtg = getWithdrawalFeeHtg(amountHtg);
    const totalPlayerDebitHtg = amountHtg + feeHtg;
    const { systemShareHtg, agentCommissionHtg } = splitWithdrawalFee(feeHtg);

    const projectedAppAfterWithdrawal =
      agent.appBalanceHtg + amountHtg + agentCommissionHtg;
    if (projectedAppAfterWithdrawal > maxAppBalanceHtg) {
      throw new Error(
        `Kont aplikasyon ajan an rive nan limit ${maxAppBalanceHtg.toLocaleString('en-US')} HTG. Fè depo avan pou w ka kontinye fè retrè.`
      );
    }

    const playerBalanceHtg: number = player.wallet?.balanceHtg ?? 0;
    if (playerBalanceHtg < totalPlayerDebitHtg) {
      throw new Error(
        `Balans jwè a pa sifi. Li bezwen omwen ${totalPlayerDebitHtg.toLocaleString('en-US')} HTG (${amountHtg.toLocaleString('en-US')} HTG + ${feeHtg.toLocaleString('en-US')} HTG frè).`
      );
    }

    const startOfDay = new Date();
    startOfDay.setHours(0, 0, 0, 0);

    const dailyAgg = await prisma.agentTransaction.aggregate({
      where: {
        playerUserId: player.id,
        type: AgentTxType.WITHDRAWAL,
        status: AgentTxStatus.COMPLETED,
        createdAt: { gte: startOfDay },
      },
      _sum: { amountHtg: true },
    });

    const withdrawnTodayHtg = dailyAgg._sum.amountHtg ?? 0;
    if (withdrawnTodayHtg + amountHtg > DAILY_PLAYER_WITHDRAWAL_LIMIT_HTG) {
      const remainingDaily = Math.max(0, DAILY_PLAYER_WITHDRAWAL_LIMIT_HTG - withdrawnTodayHtg);
      throw new Error(
        `Limit retrè jounal jwè a se 100,000 HTG. Li rete ${remainingDaily.toLocaleString('en-US')} HTG disponib pou jodi a.`
      );
    }

    const pinPromptMessage = `Ou deside retire ${amountHtg.toLocaleString('en-US')} HTG kay ${agent.displayName}. Antre kòd PIN ou pou konfime.`;
    const pinExpiresAt = new Date(Date.now() + PIN_PROMPT_TTL_SECONDS * 1000);

    const tx = await prisma.agentTransaction.create({
      data: {
        referenceCode: generateTxRef('RET'),
        idempotencyKey,
        agentId: agent.id,
        playerUserId: player.id,
        playerUsername: player.username ?? null,
        playerEmail: player.email ?? null,
        type: AgentTxType.WITHDRAWAL,
        status: AgentTxStatus.PENDING_PIN,
        amountHtg,
        feeHtg,
        totalPlayerDebitHtg,
        systemShareHtg,
        agentCommissionHtg,
        appBalanceBeforeHtg: agent.appBalanceHtg,
        appBalanceAfterHtg: agent.appBalanceHtg,
        cashBoxBeforeHtg: agent.cashBoxBalanceHtg,
        cashBoxAfterHtg: agent.cashBoxBalanceHtg,
        pinPromptMessage,
        pinExpiresAt,
      },
    });

    return {
      transactionId: tx.id,
      referenceCode: tx.referenceCode,
      agentName: agent.displayName,
      amountHtg,
      feeHtg,
      totalPlayerDebitHtg,
      pinPromptMessage,
      pinExpiresAt,
    };
  }

  async confirmWithdrawalWithPlayerPin(params: {
    playerUserId: string;
    transactionId: string;
    verifyPlayerPinFn: (userId: string, pin: string) => Promise<boolean>;
    pin: string;
  }) {
    const { playerUserId, transactionId, verifyPlayerPinFn, pin } = params;

    const tx = await prisma.agentTransaction.findUnique({
      where: { id: transactionId },
      include: { agent: { include: { plan: true } } },
    });

    if (!tx || tx.playerUserId !== playerUserId || tx.type !== AgentTxType.WITHDRAWAL) {
      throw new Error('Demann retrè a pa jwenn.');
    }
    if (tx.status !== AgentTxStatus.PENDING_PIN || !tx.pinExpiresAt) {
      throw new Error('Demann retrè sa a pa an atant konfimasyon PIN ankò.');
    }
    if (new Date() > tx.pinExpiresAt) {
      await prisma.agentTransaction.update({
        where: { id: tx.id },
        data: { status: AgentTxStatus.EXPIRED },
      });
      throw new Error('Tan pou konfime PIN retrè a ekspire.');
    }

    const pinValid = await verifyPlayerPinFn(playerUserId, pin);
    if (!pinValid) {
      throw new Error('Kòd PIN sekirite aplikasyon an pa bon.');
    }

    const planSpec = DEFAULT_PLANS[tx.agent.planTier];
    const maxAppBalanceHtg =
      tx.agent.plan?.maxAppBalanceHtg ?? planSpec.maxAppBalanceHtg;

    return prisma.$transaction(async (db) => {
      const freshAgent = await db.agentProfile.findUniqueOrThrow({
        where: { id: tx.agentId },
      });
      const freshWallet = await (db as any).wallet.findUniqueOrThrow({
        where: { userId: playerUserId },
      });

      if (freshWallet.balanceHtg < tx.totalPlayerDebitHtg) {
        throw new Error('Balans jwè a pa sifi ankò.');
      }

      const nextAppBalance =
        freshAgent.appBalanceHtg + tx.amountHtg + tx.agentCommissionHtg;
      if (nextAppBalance > maxAppBalanceHtg) {
        throw new Error('Plafon kont aplikasyon ajan an ta depase.');
      }

      const nextCashBox = Math.max(0, freshAgent.cashBoxBalanceHtg - tx.amountHtg);
      const nextCommissionBalance =
        freshAgent.commissionBalanceHtg + tx.agentCommissionHtg;
      const nextPlayerBalance = freshWallet.balanceHtg - tx.totalPlayerDebitHtg;

      await (db as any).wallet.update({
        where: { userId: playerUserId },
        data: { balanceHtg: nextPlayerBalance },
      });

      await db.agentProfile.update({
        where: { id: freshAgent.id },
        data: {
          appBalanceHtg: nextAppBalance,
          cashBoxBalanceHtg: nextCashBox,
          commissionBalanceHtg: nextCommissionBalance,
        },
      });

      await db.agentTransaction.update({
        where: { id: tx.id },
        data: {
          status: AgentTxStatus.COMPLETED,
          appBalanceBeforeHtg: freshAgent.appBalanceHtg,
          appBalanceAfterHtg: nextAppBalance,
          cashBoxBeforeHtg: freshAgent.cashBoxBalanceHtg,
          cashBoxAfterHtg: nextCashBox,
          completedAt: new Date(),
        },
      });

      return {
        playerMessage: `Ou retire ${tx.amountHtg.toLocaleString('en-US')} HTG avèk siksè. Ou rete ${nextPlayerBalance.toLocaleString('en-US')} HTG sou kont ou. Mèsi paske ou jwe Lido Lakay.`,
        agentMessage: 'Kòd PIN konfime avèk siksè.',
        remainingPlayerBalanceHtg: nextPlayerBalance,
        agentCommissionEarnedHtg: tx.agentCommissionHtg,
        systemShareEarnedHtg: tx.systemShareHtg,
        agentAppBalanceHtg: nextAppBalance,
        agentCashBoxBalanceHtg: nextCashBox,
        referenceCode: tx.referenceCode,
      };
    });
  }

  async getAgentCommissionSummary(
    agentUserId: string,
    period: 'day' | 'month' | 'year' = 'day'
  ) {
    const { agent } = await this.getValidatedAgent(agentUserId);
    const now = new Date();
    let startDate: Date;

    if (period === 'year') {
      startDate = new Date(now.getFullYear(), 0, 1, 0, 0, 0, 0);
    } else if (period === 'month') {
      startDate = new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0);
    } else {
      startDate = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0);
    }

    const agg = await prisma.agentTransaction.aggregate({
      where: {
        agentId: agent.id,
        type: AgentTxType.WITHDRAWAL,
        status: AgentTxStatus.COMPLETED,
        completedAt: { gte: startDate },
      },
      _sum: { agentCommissionHtg: true },
      _count: { id: true },
    });

    return {
      agentCode: agent.agentCode,
      agentName: agent.displayName,
      planTier: agent.planTier,
      period,
      periodCommissionHtg: agg._sum.agentCommissionHtg ?? 0,
      totalCommissionBalanceHtg: agent.commissionBalanceHtg,
      appBalanceHtg: agent.appBalanceHtg,
      cashBoxBalanceHtg: agent.cashBoxBalanceHtg,
      completedWithdrawalsCount: agg._count.id ?? 0,
    };
  }
}