import { Request, Response, NextFunction } from 'express';
import { verifyToken } from '../utils/jwt.util';
import { prisma } from '../config/database';

export interface AuthRequest extends Request {
  user?: {
    id: string;
    role: 'PLAYER' | 'ADMIN';
  };
}

export async function authMiddleware(req: AuthRequest, res: Response, next: NextFunction): Promise<void> {
  try {
    const header = req.headers.authorization;
    if (!header || !header.startsWith('Bearer ')) {
      res.status(401).json({ success: false, message: 'Aksè refize: jeton manke' });
      return;
    }

    const token = header.split(' ')[1];
    const decoded = verifyToken(token);

    const user = await prisma.user.findUnique({
      where: { id: decoded.userId },
      select: { id: true, role: true, isActive: true, isDeleted: true },
    });

    if (!user || !user.isActive || user.isDeleted) {
      res.status(401).json({ success: false, message: 'Kont sa a pa aktif oswa li efase' });
      return;
    }

    req.user = { id: user.id, role: user.role };
    next();
  } catch {
    res.status(401).json({ success: false, message: 'Jeton pa valid oswa li ekspire' });
  }
}