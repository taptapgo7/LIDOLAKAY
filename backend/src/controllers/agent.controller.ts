import { Request, Response } from 'express';
import { PrismaClient } from '@prisma/client';
import { AgentService } from '../services/agent.service';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();
const agentService = new AgentService();

export class AgentController {
// Rechèch jwè pa @username pou ajan otorize (paj Depo / Retrè)
async searchPlayerByUsername(req: Request, res: Response) {
try {
  const raw = String(req.query.username || req.query.q || '').trim();
  const cleanHandle = raw.startsWith('@') ? raw.slice(1).toLowerCase() : raw.toLowerCase();
  if (!cleanHandle) {
    return res.status(400).json({ success: false, message: 'Antre @username jwè a.' });
  }

  const player = await (prisma as any).user.findFirst({
    where: {
      role: 'PLAYER',
      isDeleted: false,
      username: { equals: cleanHandle, mode: 'insensitive' },
    },
    select: {
      id: true,
      username: true,
      fullName: true,
      avatarUrl: true,
    },
  });

  if (!player) {
    return res.status(404).json({ success: false, message: 'Yo pa jwenn jwè a.' });
  }

  return res.json({ success: true, data: player });
} catch (err: any) {
  return res.status(400).json({ success: false, message: err.message });
}
}

  // Dashboard + ti kont komisyon (Jou / Mwa / Ane)
  async getDashboard(req: Request, res: Response) {
    try {
      const userId = (req as any).user?.id;
      const period = (req.query.period as 'day' | 'month' | 'year') || 'day';
      const summary = await agentService.getAgentCommissionSummary(userId, period);
      return res.json({ success: true, data: summary });
    } catch (err: any) {
      return res.status(400).json({ success: false, message: err.message });
    }
  }

  // Istorik tranzaksyon ajan an (DEPOSIT oswa WITHDRAWAL)
  async getTransactions(req: Request, res: Response) {
    try {
      const userId = (req as any).user?.id;
      const type = req.query.type as 'DEPOSIT' | 'WITHDRAWAL' | undefined;
      const agent = await prisma.agentProfile.findUnique({ where: { userId } });
      if (!agent) {
        return res.status(404).json({ success: false, message: 'Ajan pa jwenn.' });
      }

      const items = await prisma.agentTransaction.findMany({
        where: {
          agentId: agent.id,
          ...(type ? { type } : {}),
        },
        orderBy: { createdAt: 'desc' },
        take: 100,
      });

      return res.json({ success: true, data: items });
    } catch (err: any) {
      return res.status(400).json({ success: false, message: err.message });
    }
  }

  // Etap 1 Depo: voye OTP 6 chif bay jwè a (0% frè)
  async initiateDeposit(req: Request, res: Response) {
    try {
      const userId = (req as any).user?.id;
      const { playerIdentifier, amountHtg, idempotencyKey } = req.body;
      const result = await agentService.initiateDeposit({
        agentUserId: userId,
        playerIdentifier,
        amountHtg: Number(amountHtg),
        idempotencyKey: idempotencyKey || `dep-${userId}-${Date.now()}`,
      });

      // Emit OTP via Socket.IO bay jwè a si konekte
      const io = req.app.get('io');
      if (io && (result as any)._deliveryOtpForChannel) {
        const tx = await prisma.agentTransaction.findUnique({
          where: { id: (result as any).transactionId },
        });
        if (tx) {
          io.to(`user:${tx.playerUserId}`).emit('agent:deposit_otp', {
            transactionId: tx.id,
            referenceCode: tx.referenceCode,
            otpCode: (result as any)._deliveryOtpForChannel,
            amountHtg: tx.amountHtg,
            expiresAt: tx.otpExpiresAt,
          });
        }
      }

      const { _deliveryOtpForChannel, ...safeResponse } = result as any;
      return res.json({ success: true, data: safeResponse });
    } catch (err: any) {
      return res.status(400).json({ success: false, message: err.message });
    }
  }

  // Etap 2 Depo: valide OTP 6 chif (si ekspire -> closePageOnExpire: true)
  async confirmDeposit(req: Request, res: Response) {
    try {
      const userId = (req as any).user?.id;
      const { transactionId, otpCode } = req.body;
      const result = await agentService.confirmDepositWithOtp({
        agentUserId: userId,
        transactionId,
        otpCode,
      });
      return res.json({ success: true, data: result });
    } catch (err: any) {
      return res.status(400).json({ success: false, message: err.message });
    }
  }

  // Etap 1 Retrè: lanse demann retrè + pop-up PIN bay jwè a (avèk non ajan an)
  async initiateWithdrawal(req: Request, res: Response) {
    try {
      const userId = (req as any).user?.id;
      const { playerIdentifier, amountHtg, idempotencyKey } = req.body;
      const result = await agentService.initiateWithdrawal({
        agentUserId: userId,
        playerIdentifier,
        amountHtg: Number(amountHtg),
        idempotencyKey: idempotencyKey || `ret-${userId}-${Date.now()}`,
      });

      const io = req.app.get('io');
      if (io && (result as any).transactionId) {
        const tx = await prisma.agentTransaction.findUnique({
          where: { id: (result as any).transactionId },
        });
        if (tx) {
          io.to(`user:${tx.playerUserId}`).emit('agent:withdrawal_pin_prompt', {
            transactionId: tx.id,
            referenceCode: tx.referenceCode,
            agentName: (result as any).agentName,
            amountHtg: tx.amountHtg,
            feeHtg: tx.feeHtg,
            totalPlayerDebitHtg: tx.totalPlayerDebitHtg,
            message: tx.pinPromptMessage,
            expiresAt: tx.pinExpiresAt,
          });
        }
      }

      return res.json({ success: true, data: result });
    } catch (err: any) {
      return res.status(400).json({ success: false, message: err.message });
    }
  }

  // Etap 2 Retrè: jwè a konfime avèk PIN sekirite aplikasyon li
  async confirmWithdrawalPin(req: Request, res: Response) {
    try {
      const playerUserId = (req as any).user?.id;
      const { transactionId, pin } = req.body;

      const result = await agentService.confirmWithdrawalWithPlayerPin({
        playerUserId,
        transactionId,
        pin,
        verifyPlayerPinFn: async (uid: string, rawPin: string) => {
          const user = await (prisma as any).user.findUnique({ where: { id: uid } });
          if (!user || !user.appPinHash) return false;
          return bcrypt.compare(rawPin, user.appPinHash);
        },
      });

      const io = req.app.get('io');
      if (io) {
        const tx = await prisma.agentTransaction.findUnique({
          where: { id: transactionId },
          include: { agent: true },
        });
        if (tx) {
          io.to(`user:${tx.agent.userId}`).emit('agent:withdrawal_confirmed', result);
        }
      }

      return res.json({ success: true, data: result });
    } catch (err: any) {
      return res.status(400).json({ success: false, message: err.message });
    }
  }
}