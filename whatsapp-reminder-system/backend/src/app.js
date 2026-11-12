const express = require('express');
const cors = require('cors');
const setupRoutes = require('./routes');
const errorHandler = require('./middleware/errorHandler');
const logger = require('./utils/logger');

function createApp() {
  const app = express();

  app.use(express.json({ limit: '10kb' }));
  app.use(express.urlencoded({ limit: '10kb', extended: true }));

  app.use(cors({
    origin: process.env.FRONTEND_URL || 'http://localhost:3000',
    credentials: true,
  }));

  app.use((req, res, next) => {
    logger.info('Incoming request', { method: req.method, path: req.path });
    next();
  });

  setupRoutes(app);
  app.use(errorHandler);

  return app;
}

module.exports = createApp;
