import http from 'http';
import { Server } from 'socket.io';
import app from './app';
import { env } from './config/env';
import { connectDatabase, prisma } from './config/database';
import { initFirebase } from './config/firebase/firebase.config';
import { registerSocketHandlers } from './sockets/socket.handler';
import { hashPin } from './utils/hash.util';
import { seedDefaultChampionships, startChampionshipScheduler } from './services/championship.service';

async function seedDefaults(): Promise<void> {
  const existingAdmin = await prisma.user.findUnique({
    where: { phone: env.adminDefaultPhone },
  });

  if (!existingAdmin) {
    const pinHash = await hashPin(env.adminDefaultPin);
    await prisma.user.create({
      data: {
        phone: env.adminDefaultPhone,
        pinHash,
        fullName: 'Administratè Lido Lakay',
        username: 'admin_lidolakay',
        city: 'Pòtoprens',
        birthDate: new Date('1990-01-01'),
        role: 'ADMIN',
        kycStatus: 'APPROVED',
        referralCode: 'ADMIN001',
        wallet: {
          create: { balance: 0, lockedBalance: 0 },
        },
      },
    });
  }

  await prisma.paymentConfig.upsert({
    where: { method: 'MONCASH' },
    update: {},
    create: {
      method: 'MONCASH',
      accountName: 'Lido Lakay MonCash',
      accountPhone: '+50930000000',
      isActive: true,
    },
  });

  await prisma.paymentConfig.upsert({
    where: { method: 'NATCASH' },
    update: {},
    create: {
      method: 'NATCASH',
      accountName: 'Lido Lakay Natcash',
      accountPhone: '+50940000000',
      isActive: true,
    },
  });
}

async function bootstrap(): Promise<void> {
  initFirebase();
  await connectDatabase();
  await seedDefaults();
  await seedDefaultChampionships();
  startChampionshipScheduler();

  const server = http.createServer(app);
  const io = new Server(server, {
    cors: { origin: '*' },
  });

  registerSocketHandlers(io);

  server.listen(env.port, () => {
    process.stdout.write(`Lido Lakay Server kouri sou port ${env.port}\n`);
  });
}

bootstrap().catch((err) => {
  process.stderr.write(`Erè demaraj sèvè a: ${err.message}\n`);
  process.exit(1);
});