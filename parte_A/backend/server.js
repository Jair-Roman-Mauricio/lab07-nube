const express = require('express');
const { Pool } = require('pg');
const cors = require('cors');
const os = require('os');

const app = express();
const PORT = parseInt(process.env.PORT) || 3000;
const INSTANCE_NAME = process.env.INSTANCE_NAME || 'Backend';

app.use(cors());
app.use(express.json());

// ── Conexión a PostgreSQL ─────────────────────────────────────────
const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT) || 5432,
  database: process.env.DB_NAME || 'labdb',
  user: process.env.DB_USER || 'labuser',
  password: process.env.DB_PASSWORD || 'labpassword',
});

// ── Inicializar tabla si no existe ────────────────────────────────
async function initDB() {
  const client = await pool.connect();
  try {
    await client.query(`
      CREATE TABLE IF NOT EXISTS tasks (
        id         SERIAL PRIMARY KEY,
        title      VARCHAR(255) NOT NULL,
        created_at TIMESTAMP   DEFAULT NOW()
      )
    `);
    console.log(`[${INSTANCE_NAME}] Base de datos inicializada correctamente`);
  } finally {
    client.release();
  }
}

// ── Health check (muestra qué instancia respondió) ────────────────
app.get('/api/health', (req, res) => {
  res.json({
    status: 'ok',
    instance: INSTANCE_NAME,
    hostname: os.hostname(),
    timestamp: new Date().toISOString(),
  });
});

// ── GET /api/tasks ─────────────────────────────────────────────────
app.get('/api/tasks', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM tasks ORDER BY created_at DESC'
    );
    res.json({
      tasks: result.rows,
      servedBy: INSTANCE_NAME,
    });
  } catch (err) {
    console.error(`[${INSTANCE_NAME}] Error en GET /api/tasks:`, err.message);
    res.status(500).json({ error: 'Error de base de datos' });
  }
});

// ── POST /api/tasks ────────────────────────────────────────────────
app.post('/api/tasks', async (req, res) => {
  const { title } = req.body;
  if (!title || title.trim() === '') {
    return res.status(400).json({ error: 'El campo title es requerido' });
  }
  try {
    const result = await pool.query(
      'INSERT INTO tasks (title) VALUES ($1) RETURNING *',
      [title.trim()]
    );
    res.status(201).json({
      task: result.rows[0],
      servedBy: INSTANCE_NAME,
    });
  } catch (err) {
    console.error(`[${INSTANCE_NAME}] Error en POST /api/tasks:`, err.message);
    res.status(500).json({ error: 'Error de base de datos' });
  }
});

// ── DELETE /api/tasks/:id ──────────────────────────────────────────
app.delete('/api/tasks/:id', async (req, res) => {
  const id = parseInt(req.params.id);
  if (isNaN(id)) {
    return res.status(400).json({ error: 'ID inválido' });
  }
  try {
    await pool.query('DELETE FROM tasks WHERE id = $1', [id]);
    res.json({ success: true, servedBy: INSTANCE_NAME });
  } catch (err) {
    console.error(`[${INSTANCE_NAME}] Error en DELETE /api/tasks/${id}:`, err.message);
    res.status(500).json({ error: 'Error de base de datos' });
  }
});

// ── Inicializar y arrancar ─────────────────────────────────────────
initDB()
  .then(() => {
    app.listen(PORT, () => {
      console.log(`[${INSTANCE_NAME}] Escuchando en el puerto ${PORT}`);
    });
  })
  .catch((err) => {
    console.error(`[${INSTANCE_NAME}] Error al inicializar la BD:`, err.message);
    process.exit(1);
  });
