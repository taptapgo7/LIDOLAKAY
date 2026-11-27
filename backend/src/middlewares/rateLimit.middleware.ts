import rateLimit from 'express-rate-limit';

export const globalApiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 300,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Ou fè twòp rekèt. Tanpri tann kèk minit anvan ou eseye ankò.',
  },
});

export const authStrictLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 10,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Twòp tantativ koneksyon oswa OTP. Kont lan bloke tanporèman pou 15 minit pou sekirite w.',
  },
});

export const financialLimiter = rateLimit({
  windowMs: 10 * 60 * 1000,
  max: 15,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Twòp operasyon finansye nan yon ti tan. Tann kèk minit.',
  },
});