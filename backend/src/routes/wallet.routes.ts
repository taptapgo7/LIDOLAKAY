import { Router } from 'express';
import { authMiddleware, AuthRequest } from '../middlewares/auth.middleware';
import { uploadMiddleware } from '../middlewares/upload.middleware';
import { financialLimiter } from '../middlewares/rateLimit.middleware';
import { depositController, getWalletController, withdrawController } from '../controllers/wallet.controller';
import { createMonCashPayment, verifyAndCreditMonCashOrder } from '../services/moncash.service';

const router = Router();

router.get('/', authMiddleware, getWalletController);
router.post('/deposit', authMiddleware, financialLimiter, uploadMiddleware.single('proof'), depositController);
router.post('/withdraw', authMiddleware, financialLimiter, withdrawController);

// === DEPO OTOMATIK MONCASH (SANDBOX / LIVE) ===
router.post('/moncash/create', authMiddleware, financialLimiter, async (req: AuthRequest, res, next) => {
  try {
    const amount = Number(req.body?.amount || 0);
    const data = await createMonCashPayment(req.user!.id, amount);
    res.status(201).json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

router.post('/moncash/verify', authMiddleware, async (req: AuthRequest, res, next) => {
  try {
    const orderId = req.body?.orderId ? String(req.body.orderId) : undefined;
    const transactionId = req.body?.transactionId ? String(req.body.transactionId) : undefined;
    const data = await verifyAndCreditMonCashOrder({
      orderId,
      moncashTransactionId: transactionId,
      userId: req.user!.id,
    });
    res.json({ success: true, data });
  } catch (err) {
    next(err);
  }
});

// Return URL & Alert URL pou Digicel MonCash rele otomatikman
router.all('/moncash/return', async (req, res) => {
  const transactionId = String(req.query?.transactionId || req.body?.transactionId || '').trim();
  const orderId = String(req.query?.orderId || req.body?.orderId || '').trim();
  try {
    if (transactionId || orderId) {
      await verifyAndCreditMonCashOrder({
        orderId: orderId || undefined,
        moncashTransactionId: transactionId || undefined,
      });
    }
    res.status(200).send(
      '<html><body style="font-family:sans-serif;text-align:center;padding:40px;background:#06237A;color:#fff;">' +
        '<h1 style="color:#FFD11A;">Lido Lakay</h1>' +
        '<h2>Pèman MonCash Konfime!</h2>' +
        '<p>Bous ou kredite otomatikman. Ou mèt retounen nan aplikasyon Lido Lakay la kounye a.</p>' +
        '</body></html>'
    );
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : 'Verifikasyon an kou';
    res.status(200).send(
      `<html><body style="font-family:sans-serif;text-align:center;padding:40px;background:#06237A;color:#fff;">` +
        `<h1 style="color:#FFD11A;">Lido Lakay</h1><p>${msg}</p></body></html>`
    );
  }
});

router.all('/moncash/alert', async (req, res) => {
  const transactionId = String(req.query?.transactionId || req.body?.transactionId || '').trim();
  const orderId = String(req.query?.orderId || req.body?.orderId || '').trim();
  try {
    if (transactionId || orderId) {
      await verifyAndCreditMonCashOrder({
        orderId: orderId || undefined,
        moncashTransactionId: transactionId || undefined,
      });
    }
  } catch {
    // Ignore si deja kredite
  }
  res.json({ received: true });
});

export default router;