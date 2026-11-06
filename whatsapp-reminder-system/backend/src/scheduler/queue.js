const { Queue } = require('bullmq');
const redis = require('../config/redis');
const logger = require('../utils/logger');

const reminderQueue = new Queue('reminders', { connection: redis });

reminderQueue.on('completed', (job) => {
  logger.info('Job completed', { jobId: job.id, reminderId: job.data.id });
});

reminderQueue.on('failed', (job, err) => {
  logger.error('Job failed', {
    jobId: job.id,
    reminderId: job.data.id,
    error: err.message,
  });
});

module.exports = reminderQueue;
