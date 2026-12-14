import express from 'express';
import {
  register,
  login,
  getMe,
  updateMe,
} from '../controllers/authController.js';
import multer from 'multer';
import {
  getMyProfilePhoto,
  updateProfilePhoto,
} from '../controllers/profilePhotoController.js';
import authMiddleware from '../middleware/authMiddleware.js';

const router = express.Router();
const profilePhotoUpload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 2 * 1024 * 1024,
    files: 1,
    fields: 0,
    parts: 1,
  },
});

const handleProfilePhotoUpload = (req, res, next) => {
  profilePhotoUpload.single('photo')(req, res, (error) => {
    if (!error) return next();

    if (error instanceof multer.MulterError) {
      const status = error.code === 'LIMIT_FILE_SIZE' ? 413 : 400;
      return res.status(status).json({
        success: false,
        message: status === 413
          ? 'Ukuran foto maksimal 2 MB.'
          : 'Upload foto profil tidak valid.',
      });
    }

    return next(error);
  });
};

router.post('/register', register);
router.post('/login', login);

// Endpoint yang membutuhkan autentikasi
router.get('/me', authMiddleware, getMe);
router.put('/me', authMiddleware, updateMe);
router.get('/me/photo', authMiddleware, getMyProfilePhoto);
router.put('/me/photo', authMiddleware, handleProfilePhotoUpload, updateProfilePhoto);

export default router;