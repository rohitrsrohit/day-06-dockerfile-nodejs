const express = require('express');
const os = require('os');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;
const ENV  = process.env.NODE_ENV || 'development';

app.use(express.json());
app.use(express.static(path.join(__dirname, '../public')));

// ── Health check ──────────────────────────────────────────────────────────────
app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    uptime: process.uptime().toFixed(2) + 's',
    timestamp: new Date().toISOString(),
    environment: ENV,
  });
});

// ── Info endpoint ─────────────────────────────────────────────────────────────
app.get('/info', (req, res) => {
  res.json({
    app: 'Day 06 — Multi-Stage Dockerfile',
    version: process.env.APP_VERSION || '1.0.0',
    node: process.version,
    platform: os.platform(),
    hostname: os.hostname(),
    memory: {
      total: (os.totalmem() / 1024 / 1024).toFixed(0) + ' MB',
      free:  (os.freemem()  / 1024 / 1024).toFixed(0) + ' MB',
    },
    environment: ENV,
  });
});

// ── API route ─────────────────────────────────────────────────────────────────
app.get('/api/greet', (req, res) => {
  const name = req.query.name || 'DevOps Engineer';
  res.json({ message: `Hello, ${name}! 🚀 Running in Docker.` });
});

// ── Root ──────────────────────────────────────────────────────────────────────
app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, '../public/index.html'));
});

// ── 404 ───────────────────────────────────────────────────────────────────────
app.use((req, res) => {
  res.status(404).json({ error: 'Not found', path: req.path });
});

// ── Start ─────────────────────────────────────────────────────────────────────
const server = app.listen(PORT, () => {
  console.log(`✅ Server running on port ${PORT} [${ENV}]`);
  console.log(`   Health : http://localhost:${PORT}/health`);
  console.log(`   Info   : http://localhost:${PORT}/info`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('SIGTERM received — shutting down gracefully');
  server.close(() => process.exit(0));
});

module.exports = app;
