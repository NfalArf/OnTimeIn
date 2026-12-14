import { getProfilePhoto, saveProfilePhoto } from '../services/profilePhotoStorage.js';

export const updateProfilePhoto = async (req, res) => {
  if (!req.file) {
    return res.status(400).json({
      success: false,
      message: 'Pilih foto profil terlebih dahulu.',
    });
  }

  try {
    const mimeType = await saveProfilePhoto(req.user.id, req.file.buffer);

    return res.status(200).json({
      success: true,
      message: 'Foto profil berhasil diperbarui.',
      data: { mimeType },
    });
  } catch (error) {
    if (error.statusCode === 413) {
      return res.status(413).json({
        success: false,
        message: error.message,
      });
    }

    if (error.statusCode === 415) {
      return res.status(415).json({
        success: false,
        message: error.message,
      });
    }

    console.error('Update profile photo error:', error.message);
    return res.status(500).json({
      success: false,
      message: 'Gagal menyimpan foto profil.',
    });
  }
};

export const getMyProfilePhoto = async (req, res) => {
  try {
    const photo = await getProfilePhoto(req.user.id);
    if (!photo) {
      return res.status(404).json({
        success: false,
        message: 'Foto profil belum diatur.',
      });
    }

    res.set({
      'Content-Type': photo.mime_type,
      'Content-Length': photo.image_data.length,
      'Cache-Control': 'private, no-store',
      'X-Content-Type-Options': 'nosniff',
    });
    return res.status(200).send(photo.image_data);
  } catch (error) {
    console.error('Get profile photo error:', error.message);
    return res.status(500).json({
      success: false,
      message: 'Gagal mengambil foto profil.',
    });
  }
};
