import { Router } from 'express';
import { AgentController } from '../controllers/agent.controller';
import { authMiddleware } from '../middlewares/auth.middleware';

const router = Router();
const controller = new AgentController();

router.get('/players/search', (req, res) => controller.searchPlayerByUsername(req, res));
router.get('/dashboard', authMiddleware, (req, res) => controller.getDashboard(req, res));
router.get('/transactions', authMiddleware, (req, res) => controller.getTransactions(req, res));
router.post('/deposit/initiate', authMiddleware, (req, res) => controller.initiateDeposit(req, res));
router.post('/deposit/confirm', authMiddleware, (req, res) => controller.confirmDeposit(req, res));
router.post('/withdrawal/initiate', authMiddleware, (req, res) => controller.initiateWithdrawal(req, res));
router.post('/withdrawal/confirm-pin', authMiddleware, (req, res) => controller.confirmWithdrawalPin(req, res));

export default router;