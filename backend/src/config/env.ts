import dotenv from 'dotenv';

dotenv.config();

export const env = {
  port: parseInt(process.env.PORT || '4000', 10),
  nodeEnv: process.env.NODE_ENV || 'development',
  databaseUrl: process.env.DATABASE_URL || '',
  jwtSecret: process.env.JWT_SECRET || 'LidoLakay_Secret_Key',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '30d',
  commissionRate: parseFloat(process.env.PLATFORM_COMMISSION_RATE || '0.10'),
  minBetHtg: parseFloat(process.env.MIN_BET_HTG || '25'),
  maxBetHtg: parseFloat(process.env.MAX_BET_HTG || '25000'),
  turnTimeoutSeconds: parseInt(process.env.TURN_TIMEOUT_SECONDS || '15', 10),
  reconnectTimeoutSeconds: parseInt(process.env.RECONNECT_TIMEOUT_SECONDS || '45', 10),
  firebaseStorageBucket: process.env.FIREBASE_STORAGE_BUCKET || '',
  adminDefaultPhone: process.env.ADMIN_DEFAULT_PHONE || '+50900000000',
  adminDefaultPin: process.env.ADMIN_DEFAULT_PIN || '123456',
};