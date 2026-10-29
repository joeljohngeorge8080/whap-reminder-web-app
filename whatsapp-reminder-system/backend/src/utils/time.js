function computeNextRun(reminder, timezone = 'UTC') {
  if (reminder.type === 'one-time') return null;

  if (reminder.interval_minutes && reminder.interval_minutes > 0) {
    const nextRun = new Date(Date.now() + reminder.interval_minutes * 60000);
    return nextRun;
  }

  if (reminder.metadata?.daily_at_time) {
    const [hours, minutes] = reminder.metadata.daily_at_time.split(':').map(Number);
    const now = new Date();
    let next = new Date();
    next.setHours(hours, minutes, 0, 0);

    if (next <= now) {
      next.setDate(next.getDate() + 1);
    }

    return next;
  }

  return null;
}

function formatTimeInTimezone(utcDate, timezone = 'UTC') {
  return new Date(utcDate).toLocaleString('en-US', { timeZone: timezone });
}

function getRetryDelay(attemptNumber = 1) {
  const backoffs = [1, 5, 30, 120, 1440];
  return backoffs[Math.min(attemptNumber - 1, 4)] * 60000;
}

module.exports = {
  computeNextRun,
  formatTimeInTimezone,
  getRetryDelay,
};
