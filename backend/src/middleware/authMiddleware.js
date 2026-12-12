
import jwt from 'jsonwebtoken';

const authMiddleware = (req, res, next) => {
  try {
    // Ambil token dari Authorization Header
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        message: 'Token autentikasi tidak ditemukan.',
      });
    }

    const token = authHeader.split(' ')[1];

    // Validasi token JWT
    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    // Simpan identitas pengguna ke request
    req.user = {
      id: decoded.sub,
      email: decoded.email,
    };

    next();
  } catch (error) {
    if (error.name === 'TokenExpiredError') {
      return res.status(401).json({
        success: false,
        message: 'Token sudah kedaluwarsa. Silakan login kembali.',
      });
    }

    return res.status(401).json({
      success: false,
      message: 'Token tidak valid.',
    });
  }
};

export default authMiddleware;
