const logger = require('../utils/logger');

function formatMessage(reminders) {
  if (!Array.isArray(reminders)) reminders = [reminders];

  if (reminders.length === 0) return '📌 You have no reminders.';

  if (reminders.length === 1) {
    const r = reminders[0];
    const emoji = r.priority === 'HIGH' ? '🔴' : r.priority === 'NORMAL' ? '🟡' : '🟢';
    let message = `${emoji} *${r.title}*`;
    if (r.details) message += `\n📝 ${r.details}`;
    return message;
  }

  const sorted = [...reminders].sort((a, b) => {
    const order = { HIGH: 0, NORMAL: 1, LOW: 2 };
    return order[a.priority] - order[b.priority];
  });

  const toShow = sorted.slice(0, 5);
  const remaining = Math.max(0, sorted.length - 5);

  let message = '📋 *Your Reminders:*\n\n';
  toShow.forEach((r, idx) => {
    const emoji = r.priority === 'HIGH' ? '🔴' : r.priority === 'NORMAL' ? '🟡' : '🟢';
    message += `${idx + 1}. ${emoji} ${r.title}\n`;
  });

  if (remaining > 0) message += `\n... and ${remaining} more`;

  return message;
}

async function sendWhatsAppMessage(reminder) {
  try {
    const message = formatMessage([reminder]);
    logger.info('Mock WhatsApp message', {
      to: reminder.phone_number,
      message: message.substring(0, 100),
    });

    // Simulate occasional failures for testing retry logic
    if (Math.random() < 0.05) {
      return { success: false, error: 'Mock network error' };
    }

    return {
      success: true,
      messageId: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 11)}`,
    };
  } catch (error) {
    logger.error('Failed to send WhatsApp message', { error: error.message });
    return { success: false, error: error.message };
  }
}

module.exports = { sendWhatsAppMessage, formatMessage };
