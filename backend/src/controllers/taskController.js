
import db from '../config/database.js';

// ==========================================
// GET: Mengambil seluruh tugas pengguna
// ==========================================
export const getTasks = async (req, res) => {
  try {
    const [tasks] = await db.query(
      `SELECT
         t.id,
         t.course_id,
         c.name AS course,
         t.title,
         t.deadline,
         t.priority,
         t.is_completed,
         t.note,
         t.created_at,
         t.updated_at
       FROM tasks t
       INNER JOIN courses c
         ON t.course_id = c.id
         AND t.user_id = c.user_id
       WHERE t.user_id = ?
       ORDER BY t.deadline ASC`,
      [req.user.id]
    );

    return res.status(200).json({
      success: true,
      message: 'Data tugas berhasil diambil.',
      data: tasks,
    });
  } catch (error) {
    console.error('Get tasks error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal mengambil data tugas.',
    });
  }
};


// ==========================================
// POST: Menambahkan tugas
// ==========================================
export const createTask = async (req, res) => {
  try {
    const {
      course_id,
      title,
      deadline,
      priority = 'normal',
      note = '',
    } = req.body;

    // Validasi input
    if (
      typeof course_id !== 'string' ||
      !course_id.trim() ||
      typeof title !== 'string' ||
      !title.trim() ||
      typeof deadline !== 'string' ||
      !deadline.trim() ||
      !['high', 'medium', 'normal'].includes(priority) ||
      typeof note !== 'string'
    ) {
      return res.status(400).json({
        success: false,
        message: 'Data tugas tidak valid atau belum lengkap.',
      });
    }

    const taskTitle = title.trim();

    if (taskTitle.length > 200) {
      return res.status(400).json({
        success: false,
        message: 'Judul tugas maksimal 200 karakter.',
      });
    }

    // Validasi format dan tanggal deadline
    const parsedDeadline = new Date(deadline);

    if (Number.isNaN(parsedDeadline.getTime())) {
      return res.status(400).json({
        success: false,
        message: 'Format deadline tidak valid.',
      });
    }

    // Pastikan mata kuliah dimiliki pengguna
    const [courses] = await db.query(
      `SELECT id
       FROM courses
       WHERE id = ? AND user_id = ?`,
      [course_id, req.user.id]
    );

    if (courses.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Mata kuliah tidak ditemukan.',
      });
    }

    // Simpan tugas
    const [result] = await db.query(
      `INSERT INTO tasks
       (user_id, course_id, title, deadline, priority, note)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [
        req.user.id,
        course_id,
        taskTitle,
        parsedDeadline,
        priority,
        note.trim(),
      ]
    );

    // Ambil kembali tugas yang baru dibuat
    const [tasks] = await db.query(
      `SELECT
         t.id,
         t.course_id,
         c.name AS course,
         t.title,
         t.deadline,
         t.priority,
         t.is_completed,
         t.note,
         t.created_at,
         t.updated_at
       FROM tasks t
       INNER JOIN courses c
         ON t.course_id = c.id
         AND t.user_id = c.user_id
       WHERE t.id = ? AND t.user_id = ?`,
      [result.insertId, req.user.id]
    );

    return res.status(201).json({
      success: true,
      message: 'Tugas berhasil ditambahkan.',
      data: tasks[0],
    });
  } catch (error) {
    console.error('Create task error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal menambahkan tugas.',
    });
  }
};


// ==========================================
// PUT: Memperbarui tugas
// ==========================================
export const updateTask = async (req, res) => {
  try {
    const { id } = req.params;
    const {
      course_id,
      title,
      deadline,
      priority,
      is_completed,
      note = '',
    } = req.body;

    // Validasi input
    if (
      typeof course_id !== 'string' ||
      !course_id.trim() ||
      typeof title !== 'string' ||
      !title.trim() ||
      typeof deadline !== 'string' ||
      !deadline.trim() ||
      !['high', 'medium', 'normal'].includes(priority) ||
      typeof is_completed !== 'boolean' ||
      typeof note !== 'string'
    ) {
      return res.status(400).json({
        success: false,
        message: 'Data tugas tidak valid atau belum lengkap.',
      });
    }

    const taskTitle = title.trim();

    if (taskTitle.length > 200) {
      return res.status(400).json({
        success: false,
        message: 'Judul tugas maksimal 200 karakter.',
      });
    }

    const parsedDeadline = new Date(deadline);

    if (Number.isNaN(parsedDeadline.getTime())) {
      return res.status(400).json({
        success: false,
        message: 'Format deadline tidak valid.',
      });
    }

    // Pastikan tugas dimiliki pengguna
    const [existingTasks] = await db.query(
      `SELECT id
       FROM tasks
       WHERE id = ? AND user_id = ?`,
      [id, req.user.id]
    );

    if (existingTasks.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Tugas tidak ditemukan.',
      });
    }

    // Pastikan mata kuliah dimiliki pengguna
    const [courses] = await db.query(
      `SELECT id
       FROM courses
       WHERE id = ? AND user_id = ?`,
      [course_id, req.user.id]
    );

    if (courses.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Mata kuliah tidak ditemukan.',
      });
    }

    await db.query(
      `UPDATE tasks
       SET course_id = ?,
           title = ?,
           deadline = ?,
           priority = ?,
           is_completed = ?,
           note = ?
       WHERE id = ? AND user_id = ?`,
      [
        course_id,
        taskTitle,
        parsedDeadline,
        priority,
        is_completed,
        note.trim(),
        id,
        req.user.id,
      ]
    );

    return res.status(200).json({
      success: true,
      message: 'Tugas berhasil diperbarui.',
    });
  } catch (error) {
    console.error('Update task error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal memperbarui tugas.',
    });
  }
};



 // ==========================================
 // DELETE: Menghapus tugas
 // ==========================================
export const deleteTask = async (req, res) => {
  try {
    const { id } = req.params;

    const [result] = await db.query(
      `DELETE FROM tasks
       WHERE id = ? AND user_id = ?`,
      [id, req.user.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: 'Tugas tidak ditemukan.',
      });
    }

    return res.status(200).json({
      success: true,
      message: 'Tugas berhasil dihapus.',
    });
  } catch (error) {
    console.error('Delete task error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Gagal menghapus tugas.',
    });
  }
};
