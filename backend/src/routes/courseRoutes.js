
import express from 'express';

import {
  getCourses,
  createCourse,
  updateCourse,
  deleteCourse,
} from '../controllers/courseController.js';

import authMiddleware from '../middleware/authMiddleware.js';

const router = express.Router();

// Semua endpoint wajib menggunakan JWT
router.use(authMiddleware);

// GET /api/courses
router.get('/', getCourses);

// POST /api/courses
router.post('/', createCourse);

// PUT /api/courses/:id
router.put('/:id', updateCourse);

// DELETE /api/courses/:id
router.delete('/:id', deleteCourse);

export default router;
