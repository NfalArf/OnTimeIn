import jwt from 'jsonwebtoken';
import db from '../config/database.js';
import bcrypt from 'bcryptjs';
import { randomUUID } from 'node:crypto';

const INITIAL_TASK_SETS = [
  {
    courses: [
      { name: 'Pemrograman Mobile', semester: 5 },
      { name: 'Basis Data', semester: 5 },
      { name: 'Bahasa Inggris', semester: 3 },
    ],
    tasks: [
      { courseIndex: 0, title: 'Laporan UI Flutter', isCompleted: true, offsetDays: -2 },
      { courseIndex: 1, title: 'Normalisasi skema database', isCompleted: false, offsetDays: 7 },
      { courseIndex: 2, title: 'Presentasi progress bahasa Inggris', isCompleted: false, offsetDays: 1 },
    ],
  },
  {
    courses: [
      { name: 'Algoritma dan Pemrograman', semester: 1 },
      { name: 'Jaringan Komputer', semester: 5 },
      { name: 'Interaksi Manusia dan Komputer', semester: 5 },
    ],
    tasks: [
      { courseIndex: 0, title: 'Revisi tugas array dan linked list', isCompleted: true, offsetDays: -3 },
      { courseIndex: 1, title: 'Praktikum konfigurasi jaringan', isCompleted: false, offsetDays: 10 },
      { courseIndex: 2, title: 'Evaluasi prototipe aplikasi', isCompleted: false, offsetDays: 2 },
    ],
  },
  {
    courses: [
      { name: 'Rekayasa Perangkat Lunak', semester: 5 },
      { name: 'Kecerdasan Buatan', semester: 6 },
      { name: 'Manajemen Proyek', semester: 6 },
    ],
    tasks: [
      { courseIndex: 0, title: 'Finalisasi diagram use case', isCompleted: true, offsetDays: -1 },
      { courseIndex: 1, title: 'Eksperimen model klasifikasi', isCompleted: false, offsetDays: 14 },
      { courseIndex: 2, title: 'Dokumentasi rencana sprint', isCompleted: false, offsetDays: 1 },
    ],
  },
];

const toMysqlUtc = (date) =>
  date.toISOString().slice(0, 19).replace('T', ' ');

const selectInitialTaskSet = (seed) => {
  const stableValue = [...seed].reduce(
    (total, character) => (total + character.charCodeAt(0)) % INITIAL_TASK_SETS.length,
    0,
  );

  return INITIAL_TASK_SETS[stableValue];
};

const createInitialAccountData = async (connection, userId) => {
  const taskSet = selectInitialTaskSet(userId);

  const courseIds = [];

  for (const course of taskSet.courses) {
    const courseId = randomUUID();
    courseIds.push(courseId);

    await connection.execute(
      `INSERT INTO courses (id, user_id, name, semester)
       VALUES (?, ?, ?, ?)`,
      [courseId, userId, course.name, course.semester],
    );
  }

  for (const task of taskSet.tasks) {
    const deadline = new Date();
    deadline.setUTCHours(23, 59, 0, 0);
    deadline.setUTCDate(deadline.getUTCDate() + task.offsetDays);

    await connection.execute(
      `INSERT INTO tasks
       (user_id, course_id, title, deadline, priority, is_completed, note)
       VALUES (?, ?, ?, ?, 'normal', ?, '')`,
      [
        userId,
        courseIds[task.courseIndex],
        task.title,
        toMysqlUtc(deadline),
        task.isCompleted ? 1 : 0,
      ],
    );
  }
};

const ensureInitialAccountData = async (connection, userId) => {
  const [[courseCount]] = await connection.execute(
    'SELECT COUNT(*) AS count FROM courses WHERE user_id = ?',
    [userId],
  );

  const [[taskCount]] = await connection.execute(
    'SELECT COUNT(*) AS count FROM tasks WHERE user_id = ?',
    [userId],
  );

  if (Number(courseCount.count) === 0) {
    await createInitialAccountData(connection, userId);
    return;
  }

  if (Number(taskCount.count) === 0) {
    const taskSet = selectInitialTaskSet(userId);
    const courseIds = [];

    for (const course of taskSet.courses) {
      const [existingCourses] = await connection.execute(
        `SELECT id
         FROM courses
         WHERE user_id = ? AND name = ? AND semester = ?
         LIMIT 1`,
        [userId, course.name, course.semester],
      );

      if (existingCourses.length > 0) {
        courseIds.push(existingCourses[0].id);
        continue;
      }

      const courseId = randomUUID();
      await connection.execute(
        `INSERT INTO courses (id, user_id, name, semester)
         VALUES (?, ?, ?, ?)`,
        [courseId, userId, course.name, course.semester],
      );
      courseIds.push(courseId);
    }

    for (const task of taskSet.tasks) {
      const deadline = new Date();
      deadline.setUTCHours(23, 59, 0, 0);
      deadline.setUTCDate(deadline.getUTCDate() + task.offsetDays);

      await connection.execute(
        `INSERT INTO tasks
         (user_id, course_id, title, deadline, priority, is_completed, note)
         VALUES (?, ?, ?, ?, 'normal', ?, '')`,
        [
          userId,
          courseIds[task.courseIndex],
          task.title,
          toMysqlUtc(deadline),
          task.isCompleted ? 1 : 0,
        ],
      );
    }
  }
};

// ==========================================
// REGISTER
// ==========================================
export const register = async (req, res) => {
  try {
    const { name, email, password } = req.body;

    // 1. Validasi input
    if (!name || !email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Nama, email, dan password wajib diisi.',
      });
    }

    if (
      typeof name !== 'string' ||
      typeof email !== 'string' ||
      typeof password !== 'string'
    ) {
      return res.status(400).json({
        success: false,
        message: 'Format input tidak valid.',
      });
    }

    const cleanName = name.trim();
    const cleanEmail = email.trim().toLowerCase();

    if (cleanName.length < 2 || cleanName.length > 100) {
      return res.status(400).json({
        success: false,
        message: 'Nama harus terdiri dari 2–100 karakter.',
      });
    }

    const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

    if (!emailPattern.test(cleanEmail) || cleanEmail.length > 255) {
      return res.status(400).json({
        success: false,
        message: 'Format email tidak valid.',
      });
    }

    if (password.length < 8) {
      return res.status(400).json({
        success: false,
        message: 'Password minimal 8 karakter.',
      });
    }

    // 2. Periksa apakah email sudah terdaftar
    const [existingUsers] = await db.execute(
      'SELECT id FROM users WHERE email = ? LIMIT 1',
      [cleanEmail]
    );

    if (existingUsers.length > 0) {
      return res.status(409).json({
        success: false,
        message: 'Email sudah terdaftar.',
      });
    }

    // 3. Hash password
    const passwordHash = await bcrypt.hash(password, 12);

    // 4. Buat UUID untuk user
    const userId = randomUUID();

    // 5. Simpan user beserta contoh tugas awal dalam satu transaksi
    const connection = await db.getConnection();

    try {
      await connection.beginTransaction();

      await connection.execute(
        `INSERT INTO users (id, name, email, password_hash)
         VALUES (?, ?, ?, ?)`,
        [userId, cleanName, cleanEmail, passwordHash],
      );

      await createInitialAccountData(connection, userId);
      await connection.commit();
    } catch (error) {
      await connection.rollback();
      throw error;
    } finally {
      connection.release();
    }

    // 6. Kirim respons tanpa password hash
    return res.status(201).json({
      success: true,
      message: 'Registrasi berhasil.',
      data: {
        id: userId,
        name: cleanName,
        email: cleanEmail,
      },
    });

  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        success: false,
        message: 'Email sudah terdaftar.',
      });
    }

    console.error('Register error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Terjadi kesalahan pada server.',
    });
  }
};

// ==========================================
// LOGIN
// ==========================================

export const login = async (req, res) => {
  try {
    const { email, password } = req.body;

    // 1. Validasi input
    if (
      typeof email !== 'string' ||
      typeof password !== 'string' ||
      !email.trim() ||
      !password
    ) {
      return res.status(400).json({
        success: false,
        message: 'Email dan password wajib diisi.',
      });
    }

    const cleanEmail = email.trim().toLowerCase();

    // 2. Cari akun berdasarkan email
    const [users] = await db.execute(
      `SELECT id, name, email, password_hash
       FROM users
       WHERE email = ?
       LIMIT 1`,
      [cleanEmail]
    );

    if (users.length === 0) {
      return res.status(401).json({
        success: false,
        message: 'Email atau password salah.',
      });
    }

    const user = users[0];

    // 3. Verifikasi password
    const passwordMatch = await bcrypt.compare(
      password,
      user.password_hash
    );

    if (!passwordMatch) {
      return res.status(401).json({
        success: false,
        message: 'Email atau password salah.',
      });
    }

    const connection = await db.getConnection();

    try {
      await connection.beginTransaction();
      await ensureInitialAccountData(connection, user.id);
      await connection.commit();
    } catch (error) {
      await connection.rollback();
      throw error;
    } finally {
      connection.release();
    }

    // 4. Periksa konfigurasi JWT
    if (!process.env.JWT_SECRET) {
      throw new Error('JWT_SECRET belum dikonfigurasi.');
    }

    // 5. Buat JWT
    const token = jwt.sign(
      {
        email: user.email,
      },
      process.env.JWT_SECRET,
      {
        subject: user.id,
        expiresIn: process.env.JWT_EXPIRES_IN || '7d',
      }
    );

    // 6. Kirim respons login
    return res.status(200).json({
      success: true,
      message: 'Login berhasil.',
      data: {
        user: {
          id: user.id,
          name: user.name,
          email: user.email,
        },
        token,
        tokenType: 'Bearer',
      },
    });

  } catch (error) {
    console.error('Login error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Terjadi kesalahan pada server.',
    });
  }
};

// ==========================================
// GET PROFILE
// ==========================================
export const getMe = async (req, res) => {
  try {
    const connection = await db.getConnection();

    try {
      await connection.beginTransaction();
      await ensureInitialAccountData(connection, req.user.id);
      await connection.commit();
    } catch (error) {
      await connection.rollback();
      throw error;
    } finally {
      connection.release();
    }

    const [users] = await db.execute(
      `SELECT id, name, email, created_at
       FROM users
       WHERE id = ?
       LIMIT 1`,
      [req.user.id]
    );

    if (users.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Pengguna tidak ditemukan.',
      });
    }

    return res.status(200).json({
      success: true,
      message: 'Data pengguna berhasil diambil.',
      data: users[0],
    });
  } catch (error) {
    console.error('Get profile error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Terjadi kesalahan pada server.',
    });
  }
};

// ==========================================
// UPDATE PROFILE (nama)
// ==========================================
export const updateMe = async (req, res) => {
  try {
    const { name } = req.body;
    const cleanName = typeof name === 'string' ? name.trim() : '';

    if (cleanName.length < 2 || cleanName.length > 100) {
      return res.status(400).json({
        success: false,
        message: 'Nama harus terdiri dari 2–100 karakter.',
      });
    }

    const [result] = await db.execute(
      'UPDATE users SET name = ? WHERE id = ?',
      [cleanName, req.user.id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: 'Pengguna tidak ditemukan.',
      });
    }

    return res.status(200).json({
      success: true,
      message: 'Profil berhasil diperbarui.',
      data: { id: req.user.id, name: cleanName },
    });
  } catch (error) {
    console.error('Update profile error:', error.message);

    return res.status(500).json({
      success: false,
      message: 'Terjadi kesalahan pada server.',
    });
  }
};