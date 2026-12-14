
import db from '../config/database.js';

const MAX_NOTE_LENGTH = 5000;
const VALID_PRIORITIES = ['high', 'medium', 'normal'];

// Memvalidasi dan mengonversi deadline UTC ke format MySQL DATETIME
const parseDeadline = (value) => {
  if (
    typeof value !== 'string' ||
    !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,3})?Z$/.test(value)
  ) {
    return null;
  }

  const date = new Date(value);

  if (Number.isNaN(date.getTime())) {
    return null;
  }

  // DATETIME TiDB menyimpan UTC tanpa penanda zona waktu.
  // Kolom deadline saat ini memiliki presisi detik.
  return date.toISOString().slice(0, 19).replace('T', ' ');
};

const isValidTaskBody = (body) => {
  return (
    body !== null &&
    typeof body === 'object' &&
    !Array.isArray(body)
  );
};

const getTaskQuery = `
  SELECT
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
`;

// ==========================================
// GET: Mengambil seluruh tugas pengguna
// ==========================================
export const getTasks = async (req, res) => {
  try {
    const [tasks] = await db.query(
      `${getTaskQuery}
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
    if (!isValidTaskBody(req.body)) {
      return res.status(400).json({
        success: false,
        message: 'Format data tugas tidak valid.',
      });
    }

    const {
      course_id,
      title,
      deadline,
      priority = 'normal',
      note = '',
    } = req.body;

    if (
      typeof course_id !== 'string' ||
      !course_id.trim() ||
      typeof title !== 'string' ||
      !title.trim() ||
      !VALID_PRIORITIES.includes(priority) ||
      typeof note !== 'string'
    ) {
      return res.status(400).json({
        success: false,
        message: 'Data tugas tidak valid atau belum lengkap.',
      });
    }

    const taskTitle = title.trim();
    const taskNote = note.trim();
    const parsedDeadline = parseDeadline(deadline);

    if (taskTitle.length > 200) {
      return res.status(400).json({
        success: false,
        message: 'Judul tugas maksimal 200 karakter.',
      });
    }

    if (taskNote.length > MAX_NOTE_LENGTH) {
      return res.status(400).json({
        success: false,
        message: `Catatan maksimal ${MAX_NOTE_LENGTH} karakter.`,
      });
    }

    if (!parsedDeadline) {
      return res.status(400).json({
        success: false,
        message: 'Deadline harus menggunakan format ISO 8601 UTC.',
      });
    }

    // Pastikan mata kuliah dimiliki pengguna
    const [courses] = await db.query(
      `SELECT id
       FROM courses
       WHERE id = ? AND user_id = ?`,
      [course_id.trim(), req.user.id]
    );

    if (courses.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Mata kuliah tidak ditemukan.',
      });
    }

    const [result] = await db.query(
      `INSERT INTO tasks
       (user_id, course_id, title, deadline, priority, note)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [
        req.user.id,
        course_id.trim(),
        taskTitle,
        parsedDeadline,
        priority,
        taskNote,
      ]
    );

    const [tasks] = await db.query(
      `${getTaskQuery}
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
    if (!isValidTaskBody(req.body)) {
      return res.status(400).json({
        success: false,
        message: 'Format data tugas tidak valid.',
      });
    }

    const { id } = req.params;

    if (!/^\d+$/.test(id) || !Number.isSafeInteger(Number(id)) || Number(id) <= 0) {
      return res.status(400).json({
        success: false,
        message: 'ID tugas tidak valid.',
      });
    }

    const {
      course_id,
      title,
      deadline,
      priority,
      is_completed,
      note = '',
    } = req.body;

    if (
      typeof course_id !== 'string' ||
      !course_id.trim() ||
      typeof title !== 'string' ||
      !title.trim() ||
      !VALID_PRIORITIES.includes(priority) ||
      typeof is_completed !== 'boolean' ||
      typeof note !== 'string'
    ) {
      return res.status(400).json({
        success: false,
        message: 'Data tugas tidak valid atau belum lengkap.',
      });
    }

    const taskTitle = title.trim();
    const taskNote = note.trim();
    const parsedDeadline = parseDeadline(deadline);

    if (taskTitle.length > 200) {
      return res.status(400).json({
        success: false,
        message: 'Judul tugas maksimal 200 karakter.',
      });
    }

    if (taskNote.length > MAX_NOTE_LENGTH) {
      return res.status(400).json({
        success: false,
        message: `Catatan maksimal ${MAX_NOTE_LENGTH} karakter.`,
      });
    }

    if (!parsedDeadline) {
      return res.status(400).json({
        success: false,
        message: 'Deadline harus menggunakan format ISO 8601 UTC.',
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
      [course_id.trim(), req.user.id]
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
        course_id.trim(),
        taskTitle,
        parsedDeadline,
        priority,
        is_completed,
        taskNote,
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

    if (!/^\d+$/.test(id) || !Number.isSafeInteger(Number(id)) || Number(id) <= 0) {
      return res.status(400).json({
        success: false,
        message: 'ID tugas tidak valid.',
      });
    }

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
