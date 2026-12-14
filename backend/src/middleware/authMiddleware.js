
import jwt from 'jsonwebtoken';

const authMiddleware = (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;

    // Pastikan Authorization Header tersedia
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        message: 'Token autentikasi tidak ditemukan.',
      });
    }

    // Ambil token
    const token = authHeader.slice(7).trim();

    if (!token) {
      return res.status(401).json({
        success: false,
        message: 'Token autentikasi tidak ditemukan.',
      });
    }

    // Pastikan JWT_SECRET tersedia
    if (!process.env.JWT_SECRET) {
      console.error('JWT_SECRET belum dikonfigurasi.');

      return res.status(500).json({
        success: false,
        message: 'Terjadi kesalahan konfigurasi server.',
      });
    }

    // Verifikasi token
    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    // Pastikan token memiliki subject (user ID)
    if (!decoded.sub) {
      return res.status(401).json({
        success: false,
        message: 'Token tidak valid.',
      });
    }

    // Simpan identitas pengguna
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

    if (
      error.name === 'JsonWebTokenError' ||
      error.name === 'NotBeforeError'
    ) {
      return res.status(401).json({
        success: false,
        message: 'Token tidak valid.',
      });
    }

    console.error('Authentication middleware error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Terjadi kesalahan autentikasi pada server.',
    });
  }
};

export default authMiddleware;
