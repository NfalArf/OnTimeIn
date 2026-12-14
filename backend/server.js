
import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';

import db from './src/config/database.js';
import authRoutes from './src/routes/authRoutes.js';
import courseRoutes from './src/routes/courseRoutes.js';
import taskRoutes from './src/routes/taskRoutes.js';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

// Middleware
app.use(cors());
app.use(express.json());

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    success: true,
    message: 'OnTimeIn Backend API is running!',
  });
});

// Health check
app.get('/api/health', (req, res) => {
  res.json({
    success: true,
    message: 'Backend is healthy',
  });
});

// Database health check
app.get('/api/db-health', async (req, res) => {
  try {
    const [rows] = await db.query(
      'SELECT DATABASE() AS database_name, VERSION() AS database_version'
    );

    res.json({
      success: true,
      message: 'TiDB connection successful',
      data: rows[0],
    });
  } catch (error) {
    console.error('Database connection error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Database connection failed',
    });
  }
});

// Auth routes
app.use('/api/auth', authRoutes);

// Course routes
app.use('/api/courses', courseRoutes);

app.use('/api/tasks', taskRoutes);

// Start server
app.listen(PORT, '0.0.0.0', () => {
  console.log(`OnTimeIn API running on port ${PORT}`);
});
