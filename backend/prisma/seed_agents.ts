import { PrismaClient, AgentPlanTier } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  const plans = [
    {
      tier: AgentPlanTier.BRONZE,
      labelHt: 'Bwonz',
      totalCapacityHtg: 50_000,
      initialAppBalanceHtg: 25_000,
      initialCashBoxHtg: 25_000,
      maxAppBalanceHtg: 50_000,
      maxWithdrawalPerTxHtg: 25_000,
    },
    {
      tier: AgentPlanTier.SILVER,
      labelHt: 'Silver',
      totalCapacityHtg: 120_000,
      initialAppBalanceHtg: 60_000,
      initialCashBoxHtg: 60_000,
      maxAppBalanceHtg: 120_000,
      maxWithdrawalPerTxHtg: 60_000,
    },
    {
      tier: AgentPlanTier.GOLD,
      labelHt: 'Gold',
      totalCapacityHtg: 250_000,
      initialAppBalanceHtg: 125_000,
      initialCashBoxHtg: 125_000,
      maxAppBalanceHtg: 250_000,
      maxWithdrawalPerTxHtg: 125_000,
    },
    {
      tier: AgentPlanTier.PLATINUM,
      labelHt: 'Platinum',
      totalCapacityHtg: 500_000,
      initialAppBalanceHtg: 250_000,
      initialCashBoxHtg: 250_000,
      maxAppBalanceHtg: 500_000,
      maxWithdrawalPerTxHtg: 250_000,
    },
  ];

  for (const plan of plans) {
    await prisma.agentPlanConfig.upsert({
      where: { tier: plan.tier },
      update: plan,
      create: plan,
    });
  }
  console.log('OK: 4 plan Ajan Otorize Lido Lakay (Bwonz, Silver, Gold, Platinum) anrejistre.');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });