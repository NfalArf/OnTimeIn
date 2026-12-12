
import db from '../config/database.js';
import { randomUUID } from 'node:crypto';

// ==========================================
// GET: Mengambil seluruh mata kuliah pengguna
// ==========================================
export const getCourses = async (req, res) => {
  try {
    const [courses] = await db.query(
      `SELECT id, name, semester, created_at, updated_at
       FROM courses
       WHERE user_id = ?
       ORDER BY semester ASC, name ASC`,
      [req.user.id]
    );

    return res.status(200).json({
      success: true,
      message: 'Data mata kuliah berhasil diambil.',
      data: courses,
    });
  } catch (error) {
    console.error('Get courses error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal mengambil data mata kuliah.',
    });
  }
};

// ==========================================
// POST: Menambahkan mata kuliah
// ==========================================
export const createCourse = async (req, res) => {
  try {
    const { name, semester } = req.body;

    // Validasi input
    if (
      typeof name !== 'string' ||
      !name.trim() ||
      !Number.isInteger(semester) ||
      semester < 1 ||
      semester > 14
    ) {
      return res.status(400).json({
        success: false,
        message: 'Nama mata kuliah dan semester 1-14 wajib diisi dengan benar.',
      });
    }

    const courseName = name.trim();

    if (courseName.length > 150) {
      return res.status(400).json({
        success: false,
        message: 'Nama mata kuliah maksimal 150 karakter.',
      });
    }

    // Membuat UUID untuk mata kuliah
    const id = randomUUID();

    await db.query(
      `INSERT INTO courses (id, user_id, name, semester)
       VALUES (?, ?, ?, ?)`,
      [id, req.user.id, courseName, semester]
    );

    return res.status(201).json({
      success: true,
      message: 'Mata kuliah berhasil ditambahkan.',
      data: {
        id,
        name: courseName,
        semester,
      },
    });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        success: false,
        message: 'Mata kuliah dengan nama dan semester tersebut sudah ada.',
      });
    }

    console.error('Create course error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal menambahkan mata kuliah.',
    });
  }
};

// ==========================================
// PUT: Memperbarui mata kuliah
// ==========================================
export const updateCourse = async (req, res) => {
  try {
    const { name, semester } = req.body;
    const { id } = req.params;

    // Validasi input
    if (
      typeof name !== 'string' ||
      !name.trim() ||
      !Number.isInteger(semester) ||
      semester < 1 ||
      semester > 14
    ) {
      return res.status(400).json({
        success: false,
        message: 'Nama mata kuliah dan semester 1-14 wajib diisi dengan benar.',
      });
    }

    const courseName = name.trim();

    if (courseName.length > 150) {
      return res.status(400).json({
        success: false,
        message: 'Nama mata kuliah maksimal 150 karakter.',
      });
    }

    const [result] = await db.query(
      `UPDATE courses
       SET name = ?, semester = ?
       WHERE id = ? AND user_id = ?`,
      [courseName, semester, id, req.user.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: 'Mata kuliah tidak ditemukan.',
      });
    }

    return res.status(200).json({
      success: true,
      message: 'Mata kuliah berhasil diperbarui.',
    });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        success: false,
        message: 'Mata kuliah dengan nama dan semester tersebut sudah ada.',
      });
    }

    console.error('Update course error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal memperbarui mata kuliah.',
    });
  }
};

// ==========================================
// DELETE: Menghapus mata kuliah
// ==========================================
export const deleteCourse = async (req, res) => {
  try {
    const { id } = req.params;

    const [result] = await db.query(
      `DELETE FROM courses
       WHERE id = ? AND user_id = ?`,
      [id, req.user.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: 'Mata kuliah tidak ditemukan.',
      });
    }

    return res.status(200).json({
      success: true,
      message: 'Mata kuliah berhasil dihapus.',
    });
  } catch (error) {
    // Mata kuliah masih memiliki tugas
    if (error.code === 'ER_ROW_IS_REFERENCED_2') {
      return res.status(409).json({
        success: false,
        message: 'Mata kuliah tidak dapat dihapus karena masih memiliki tugas.',
      });
    }

    console.error('Delete course error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal menghapus mata kuliah.',
    });
  }
};
