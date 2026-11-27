import { Server, Socket } from 'socket.io';
import { verifyToken } from '../utils/jwt.util';
import { gameManager } from '../engine/game.manager';
import { createSupportMessage } from '../services/support.service';

interface AuthenticatedSocket extends Socket {
  userId?: string;
  role?: 'PLAYER' | 'ADMIN';
  activeRoomCode?: string;
}

export function registerSocketHandlers(io: Server): void {
  gameManager.attachServer(io);

  io.use((socket: AuthenticatedSocket, next) => {
    try {
      const token = (socket.handshake.auth?.token as string) || (socket.handshake.query?.token as string);
      if (!token) {
        return next(new Error('Jeton Socket manke'));
      }
      const payload = verifyToken(token);
      socket.userId = payload.userId;
      socket.role = payload.role;
      next();
    } catch {
      next(new Error('Jeton Socket pa valid'));
    }
  });

  io.on('connection', (socket: AuthenticatedSocket) => {
    const userId = socket.userId!;
    socket.join(`user:${userId}`);
    socket.join(`support:${userId}`);

    if (socket.role === 'ADMIN') {
      socket.join('admin:room');
    }

    socket.on('match:join', (payload: { roomCode: string }) => {
      const code = String(payload.roomCode || '').trim().toUpperCase();
      if (!code) {
        return;
      }
      socket.activeRoomCode = code;
      socket.join(`match:${code}`);
      gameManager.handlePlayerReconnect(code, userId);

      const room = gameManager.getRoom(code);
      if (room) {
        socket.emit('game:state', gameManager.serializeRoom(room));
      }
    });

    socket.on('match:move', async (payload: { roomCode: string; pawnId: number; dieValue?: number }, callback?: (res: unknown) => void) => {
      const code = String(payload.roomCode || '').trim().toUpperCase();
      const result = await gameManager.handlePlayerMove(code, userId, payload.pawnId, payload.dieValue);
      if (callback) {
        callback(result);
      }
    });

    socket.on('support:send', async (payload: { content: string; targetUserId?: string }) => {
      if (!payload.content || !payload.content.trim()) {
        return;
      }

      const isFromAdmin = socket.role === 'ADMIN' && Boolean(payload.targetUserId);
      const roomUserId = isFromAdmin ? payload.targetUserId! : userId;

      const saved = await createSupportMessage({
        senderId: userId,
        roomUserId,
        content: payload.content,
        isFromAdmin,
      });

      io.to(`support:${roomUserId}`).emit('support:message', saved);
      io.to('admin:room').emit('support:message', saved);
    });

    socket.on('disconnect', () => {
      if (socket.activeRoomCode) {
        gameManager.handlePlayerDisconnect(socket.activeRoomCode, userId);
      }
    });
  });
}