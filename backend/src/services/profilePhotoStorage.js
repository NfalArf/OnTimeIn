import db from '../config/database.js';

const maxProfilePhotoBytes = 2 * 1024 * 1024;

export const detectImageMimeType = (buffer) => {
  if (
    buffer.length >= 3 &&
    buffer[0] === 0xff &&
    buffer[1] === 0xd8 &&
    buffer[2] === 0xff
  ) {
    return 'image/jpeg';
  }

  if (
    buffer.length >= 8 &&
    buffer.subarray(0, 8).equals(
      Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    )
  ) {
    return 'image/png';
  }

  if (
    buffer.length >= 12 &&
    buffer.toString('ascii', 0, 4) === 'RIFF' &&
    buffer.toString('ascii', 8, 12) === 'WEBP'
  ) {
    return 'image/webp';
  }

  return null;
};

export const saveProfilePhoto = async (userId, imageData) => {
  if (imageData.length > maxProfilePhotoBytes) {
    const error = new Error('Ukuran foto maksimal 2 MB.');
    error.statusCode = 413;
    throw error;
  }

  const mimeType = detectImageMimeType(imageData);
  if (!mimeType) {
    const error = new Error('Foto harus berformat JPEG, PNG, atau WebP.');
    error.statusCode = 415;
    throw error;
  }

  await db.execute(
    `INSERT INTO user_profile_photos
       (user_id, mime_type, image_data, file_size)
     VALUES (?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE
       mime_type = VALUES(mime_type),
       image_data = VALUES(image_data),
       file_size = VALUES(file_size),
       updated_at = CURRENT_TIMESTAMP`,
    [userId, mimeType, imageData, imageData.length],
  );

  return mimeType;
};

export const getProfilePhoto = async (userId) => {
  const [photos] = await db.execute(
    `SELECT mime_type, image_data
     FROM user_profile_photos
     WHERE user_id = ?
     LIMIT 1`,
    [userId],
  );

  return photos[0] ?? null;
};
