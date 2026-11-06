const db = require('../config/db');
const { sendWhatsAppMessage } = require('../whatsapp/sender');
const { computeNextRun } = require('../utils/time');
const logger = require('../utils/logger');

async function processReminder(jobData) {
  const client = await db.connect();

  try {
    const reminderResult = await client.query(
      `SELECT r.*, u.phone_number, u.timezone 
       FROM reminders r 
       JOIN users u ON r.user_id = u.id 
       WHERE r.id = $1 AND r.is_active = TRUE`,
      [jobData.id]
    );

    if (reminderResult.rows.length === 0) {
      logger.warn('Reminder not found or inactive', { reminderId: jobData.id });
      return { status: 'skipped', reason: 'not_found' };
    }

    const reminder = reminderResult.rows[0];

    // Send message
    const messageResult = await sendWhatsAppMessage(reminder);

    if (!messageResult.success) {
      await client.query(
        `INSERT INTO logs (reminder_id, user_id, status, error_message)
         VALUES ($1, $2, $3, $4)`,
        [jobData.id, reminder.user_id, 'failed', messageResult.error]
      );
      throw new Error(`Failed to send message: ${messageResult.error}`);
    }

    // Update reminder
    const nextRun = computeNextRun(reminder, reminder.timezone);

    await client.query(
      `UPDATE reminders 
       SET last_sent_at = NOW(), 
           next_run_time = $1, 
           is_active = $2,
           send_count = send_count + 1
       WHERE id = $3`,
      [nextRun, nextRun !== null, jobData.id]
    );

    // Log success
    await client.query(
      `INSERT INTO logs (reminder_id, user_id, status, message_id)
       VALUES ($1, $2, $3, $4)`,
      [jobData.id, reminder.user_id, 'sent', messageResult.messageId]
    );

    logger.info('Reminder processed successfully', { reminderId: jobData.id });

    return { status: 'sent', messageId: messageResult.messageId, nextRun };
  } catch (error) {
    logger.error('Error processing reminder', { reminderId: jobData.id, error: error.message });
    throw error;
  } finally {
    client.release();
  }
}

async function enqueueReminder(reminderId, scheduledTime) {
  const reminderQueue = require('./queue');

  try {
    const delay = Math.max(0, scheduledTime.getTime() - Date.now());

    const job = await reminderQueue.add(
      'send',
      { id: reminderId },
      {
        delay,
        jobId: `reminder-${reminderId}-${scheduledTime.getTime()}`,
        attempts: 3,
        backoff: { type: 'exponential', delay: 2000 },
      }
    );

    logger.info('Reminder enqueued', { reminderId, jobId: job.id, scheduledTime });

    return job;
  } catch (error) {
    logger.error('Failed to enqueue reminder', { reminderId, error: error.message });
    throw error;
  }
}

module.exports = { processReminder, enqueueReminder };
