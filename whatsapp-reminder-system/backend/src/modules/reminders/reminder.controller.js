const ReminderService = require('../../services/reminder.service');
const { ValidationError, NotFoundError } = require('../../utils/errors');
const { validateReminderTitle, validatePriority, validateReminderType } = require('../../utils/validators');
const logger = require('../../utils/logger');

const reminderService = new ReminderService();

class ReminderController {
  async create(req, res, next) {
    try {
      const userId = req.user.userId;
      const { title, details, type, interval_minutes, scheduled_time, priority, metadata } = req.body;

      if (!validateReminderTitle(title)) {
        throw new ValidationError('Title is required');
      }

      if (!validateReminderType(type)) {
        throw new ValidationError('Invalid reminder type');
      }

      if (priority && !validatePriority(priority)) {
        throw new ValidationError('Invalid priority');
      }

      const reminder = await reminderService.createReminder(userId, {
        title,
        details,
        type,
        interval_minutes,
        scheduled_time: scheduled_time ? new Date(scheduled_time) : null,
        priority: priority || 'NORMAL',
        metadata,
      });

      logger.info('Reminder created via API', { reminderId: reminder.id, userId });

      res.status(201).json({ success: true, reminder });
    } catch (error) {
      next(error);
    }
  }

  async list(req, res, next) {
    try {
      const userId = req.user.userId;
      const reminders = await reminderService.getUserReminders(userId);

      res.json({
        success: true,
        reminders,
        count: reminders.length,
      });
    } catch (error) {
      next(error);
    }
  }

  async delete(req, res, next) {
    try {
      const userId = req.user.userId;
      const { id } = req.params;

      const deleted = await reminderService.deleteReminder(id, userId);

      if (!deleted) {
        throw new NotFoundError('Reminder');
      }

      logger.info('Reminder deleted', { reminderId: id, userId });

      res.json({ success: true, message: 'Reminder deleted' });
    } catch (error) {
      next(error);
    }
  }
}

module.exports = new ReminderController();
