const db = require('../../config/db');
const { parseCommand, getCommandResponse } = require('../../whatsapp/parser');
const logger = require('../../utils/logger');

class WhatsAppWebhook {
  async handleIncoming(req, res, next) {
    try {
      const { phone_number, message_text } = req.body;

      if (!phone_number || typeof message_text !== 'string' || !message_text) {
        return res.status(400).json({ success: false, error: 'Missing fields' });
      }

      const client = await db.connect();

      try {
        const userResult = await client.query(
          'SELECT id FROM users WHERE phone_number = $1 AND deleted_at IS NULL',
          [phone_number]
        );

        if (userResult.rows.length === 0) {
          logger.warn('Incoming message from unknown user', { phone_number });
          return res.json({ success: false, reason: 'user_not_found' });
        }

        const userId = userResult.rows[0].id;

        const command = parseCommand(message_text);

        logger.info('Incoming WhatsApp command', { userId, action: command.action });

        const reminderResult = await client.query(
          `SELECT * FROM reminders 
           WHERE user_id = $1 AND is_active = TRUE
           ORDER BY last_sent_at DESC LIMIT 1`,
          [userId]
        );

        if (reminderResult.rows.length === 0) {
          return res.json({ success: true, message: 'ℹ️ No active reminders' });
        }

        const reminder = reminderResult.rows[0];

        switch (command.action) {
          case 'DONE':
            await client.query('UPDATE reminders SET is_active = FALSE WHERE id = $1', [reminder.id]);
            await client.query(
              'INSERT INTO logs (reminder_id, user_id, status) VALUES ($1, $2, $3)',
              [reminder.id, userId, 'completed']
            );
            break;

          case 'SNOOZE': {
            const snoozedUntil = new Date(Date.now() + command.minutes * 60000);
            await client.query(
              'UPDATE reminders SET next_run_time = $1, last_snooze_time = NOW() WHERE id = $2',
              [snoozedUntil, reminder.id]
            );
            await client.query(
              'INSERT INTO logs (reminder_id, user_id, status) VALUES ($1, $2, $3)',
              [reminder.id, userId, 'snoozed']
            );
            break;
          }

          case 'SKIP':
            await client.query('UPDATE reminders SET skip_count = skip_count + 1 WHERE id = $1', [reminder.id]);
            await client.query(
              'INSERT INTO logs (reminder_id, user_id, status) VALUES ($1, $2, $3)',
              [reminder.id, userId, 'skipped']
            );
            break;

          case 'STOP':
            await client.query('UPDATE reminders SET is_active = FALSE WHERE id = $1', [reminder.id]);
            break;
        }

        const response = getCommandResponse(command.action);

        res.json({ success: true, action: command.action, response });
      } finally {
        client.release();
      }
    } catch (error) {
      next(error);
    }
  }
}

module.exports = new WhatsAppWebhook();
