import express from 'express';
import {
  register,
  login,
  getMe,
  updateMe,
} from '../controllers/authController.js';

import authMiddleware from '../middleware/authMiddleware.js';

const router = express.Router();

router.post('/register', register);
router.post('/login', login);

// Endpoint yang membutuhkan autentikasi
router.get('/me', authMiddleware, getMe);
router.put('/me', authMiddleware, updateMe);

export default router;