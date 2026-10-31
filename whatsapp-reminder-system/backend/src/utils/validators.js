function validatePhoneNumber(phone) {
  const regex = /^\+?[1-9]\d{1,14}$/;
  return regex.test(phone);
}

function validateReminderTitle(title) {
  return typeof title === 'string' && title.length > 0 && title.length <= 255;
}

function validatePriority(priority) {
  return ['LOW', 'NORMAL', 'HIGH'].includes(priority);
}

function validateReminderType(type) {
  return ['one-time', 'recurring'].includes(type);
}

module.exports = {
  validatePhoneNumber,
  validateReminderTitle,
  validatePriority,
  validateReminderType,
};
