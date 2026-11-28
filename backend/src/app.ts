import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import path from 'path';
import authRoutes from './routes/auth.routes';
import agentRoutes from './routes/agent.routes';
import kycRoutes from './routes/kyc.routes';
import agentRoutes from './routes/agent.routes';
import walletRoutes from './routes/wallet.routes';
import agentRoutes from './routes/agent.routes';
import cabinRoutes from './routes/cabin.routes';
import agentRoutes from './routes/agent.routes';
import matchRoutes from './routes/match.routes';
import agentRoutes from './routes/agent.routes';
import supportRoutes from './routes/support.routes';
import agentRoutes from './routes/agent.routes';
import notificationRoutes from './routes/notification.routes';
import agentRoutes from './routes/agent.routes';
import userRoutes from './routes/user.routes';
import agentRoutes from './routes/agent.routes';
import adminRoutes from './routes/admin.routes';
import agentRoutes from './routes/agent.routes';
import communityRoutes from './routes/community.routes';
import agentRoutes from './routes/agent.routes';
import eventRoutes from './routes/event.routes';
import agentRoutes from './routes/agent.routes';
import championshipRoutes from './routes/championship.routes';
import agentRoutes from './routes/agent.routes';
import bonusRoutes from './routes/bonus.routes';
import agentRoutes from './routes/agent.routes';
import { errorMiddleware } from './middlewares/error.middleware';
import { globalApiLimiter } from './middlewares/rateLimit.middleware';

const app = express();
app.set('trust proxy', 1);

app.disable('x-powered-by');
app.use(helmet({ crossOriginResourcePolicy: false }));
app.use(cors());
app.use(express.json({ limit: '100kb' }));
app.use(express.urlencoded({ extended: true, limit: '100kb' }));
app.use('/api', globalApiLimiter);

app.use('/uploads', express.static(path.join(process.cwd(), 'uploads')));
app.use('/downloads', express.static(path.join(process.cwd(), 'downloads'), {
  setHeaders: (res, filePath) => {
    if (filePath.endsWith('.apk')) {
      res.setHeader('Content-Type', 'application/vnd.android.package-archive');
      res.setHeader('Content-Disposition', 'attachment; filename="lido-lakay.apk"');
    }
  }
}));

app.get('/health', (_req, res) => {
  res.json({ status: 'OK', service: 'Lido Lakay API' });
});

app.use('/api/auth', authRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/kyc', kycRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/wallet', walletRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/cabins', cabinRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/matches', matchRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/support', supportRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/users', userRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/community', communityRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/events', eventRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/championships', championshipRoutes);
app.use('/api/agent', agentRoutes);
app.use('/api/bonuses', bonusRoutes);
app.use('/api/agent', agentRoutes);

app.use(errorMiddleware);

export default app;