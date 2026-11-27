import { prisma } from '../config/database';

export async function getUserSupportMessages(roomUserId: string) {
  return prisma.supportMessage.findMany({
    where: { roomUserId },
    orderBy: { createdAt: 'asc' },
    include: {
      sender: {
        select: { id: true, fullName: true, username: true, avatarUrl: true, role: true },
      },
    },
  });
}

export async function createSupportMessage(input: {
  senderId: string;
  roomUserId: string;
  content: string;
  isFromAdmin: boolean;
}) {
  return prisma.supportMessage.create({
    data: {
      senderId: input.senderId,
      roomUserId: input.roomUserId,
      content: input.content.trim(),
      isFromAdmin: input.isFromAdmin,
    },
    include: {
      sender: {
        select: { id: true, fullName: true, username: true, avatarUrl: true, role: true },
      },
    },
  });
}

export async function listSupportConversations() {
  const messages = await prisma.supportMessage.findMany({
    orderBy: { createdAt: 'desc' },
    include: {
      sender: {
        select: { id: true, fullName: true, username: true, phone: true, avatarUrl: true },
      },
    },
  });

  const map = new Map<string, typeof messages[0]>();
  for (const msg of messages) {
    if (!map.has(msg.roomUserId)) {
      map.set(msg.roomUserId, msg);
    }
  }
  return Array.from(map.values());
}