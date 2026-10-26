const db = require('../config/db');
const { ValidationError } = require('../utils/errors');
const { enqueueReminder } = require('../scheduler/scheduler.service');
const { computeNextRun } = require('../utils/time');
const logger = require('../utils/logger');

class ReminderService {
  async createReminder(userId, data) {
    const client = await db.connect();

    try {
      const nextRun = computeNextRun(
        {
          type: data.type,
          interval_minutes: data.interval_minutes,
          metadata: data.metadata,
        },
        data.timezone || 'UTC'
      ) || data.scheduled_time;

      if (!nextRun || Number.isNaN(new Date(nextRun).getTime())) {
        throw new ValidationError('A valid schedule is required');
      }

      const result = await client.query(
        `INSERT INTO reminders 
         (user_id, title, details, type, interval_minutes, scheduled_time, 
          next_run_time, priority, metadata, is_active)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, TRUE)
         RETURNING *`,
        [
          userId,
          data.title,
          data.details || null,
          data.type,
          data.interval_minutes || null,
          data.scheduled_time,
          nextRun,
          data.priority || 'NORMAL',
          JSON.stringify(data.metadata || {}),
        ]
      );

      const reminder = result.rows[0];

      await enqueueReminder(reminder.id, nextRun);

      logger.info('Reminder created', { reminderId: reminder.id, userId });

      return reminder;
    } finally {
      client.release();
    }
  }

  async getUserReminders(userId) {
    const client = await db.connect();

    try {
      const result = await client.query(
        `SELECT * FROM reminders WHERE user_id = $1 AND deleted_at IS NULL 
         AND is_active = TRUE ORDER BY next_run_time ASC`,
        [userId]
      );

      return result.rows;
    } finally {
      client.release();
    }
  }

  async getReminder(reminderId, userId) {
    const client = await db.connect();

    try {
      const result = await client.query(
        `SELECT * FROM reminders WHERE id = $1 AND user_id = $2 AND deleted_at IS NULL`,
        [reminderId, userId]
      );

      return result.rows.length > 0 ? result.rows[0] : null;
    } finally {
      client.release();
    }
  }

  async deleteReminder(reminderId, userId) {
    const client = await db.connect();

    try {
      const result = await client.query(
        `UPDATE reminders 
         SET deleted_at = NOW(), is_active = FALSE
         WHERE id = $1 AND user_id = $2
         RETURNING id`,
        [reminderId, userId]
      );

      return result.rows.length > 0;
    } finally {
      client.release();
    }
  }
}

module.exports = ReminderService;
