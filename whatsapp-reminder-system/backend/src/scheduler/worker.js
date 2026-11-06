const { Worker } = require('bullmq');
const redis = require('../config/redis');
const { processReminder } = require('./scheduler.service');
const logger = require('../utils/logger');

const worker = new Worker(
  'reminders',
  async (job) => {
    logger.info('Processing reminder job', { jobId: job.id, reminderId: job.data.id });
    const result = await processReminder(job.data);
    return result;
  },
  { connection: redis, concurrency: 5 }
);

worker.on('error', (err) => {
  logger.error('Worker error', { error: err.message });
});

module.exports = worker;
