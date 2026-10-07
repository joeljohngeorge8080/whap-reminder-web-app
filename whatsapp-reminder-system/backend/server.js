require('dotenv').config();

const createApp = require('./src/app');
const logger = require('./src/utils/logger');

// Import and start worker
require('./src/scheduler/worker');

const PORT = process.env.PORT || 3000;
const app = createApp();

async function startup() {
  try {
    logger.info('Starting WhatsApp Reminder System...');

    const server = app.listen(PORT, () => {
      logger.info(`Server running on port ${PORT}`);
    });

    process.on('SIGTERM', () => {
      logger.info('SIGTERM received, shutting down gracefully');
      server.close(() => {
        logger.info('Server closed');
        process.exit(0);
      });
    });

    process.on('SIGINT', () => {
      logger.info('SIGINT received, shutting down gracefully');
      server.close(() => {
        logger.info('Server closed');
        process.exit(0);
      });
    });
  } catch (error) {
    logger.error('Startup error', { message: error.message });
    process.exit(1);
  }
}

startup();
