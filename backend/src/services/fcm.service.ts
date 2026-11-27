import { admin, isFirebaseReady } from '../config/firebase/firebase.config';
import { prisma } from '../config/database';

export async function sendPushNotification(userId: string, title: string, body: string, type = 'SYSTEM'): Promise<void> {
  await prisma.notification.create({
    data: { userId, title, body, type },
  });

  if (!isFirebaseReady()) {
    return;
  }

  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: { fcmToken: true },
  });

  if (!user?.fcmToken) {
    return;
  }

  try {
    await admin.messaging().send({
      token: user.fcmToken,
      notification: { title, body },
      data: { type },
    });
  } catch {
    await prisma.user.update({
      where: { id: userId },
      data: { fcmToken: null },
    });
  }
}