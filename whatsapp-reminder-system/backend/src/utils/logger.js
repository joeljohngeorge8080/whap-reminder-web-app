const LOG_LEVELS = {
  ERROR: 0,
  WARN: 1,
  INFO: 2,
  DEBUG: 3,
};

const currentLevel = LOG_LEVELS[(process.env.LOG_LEVEL || 'INFO').toUpperCase()] ?? LOG_LEVELS.INFO;

function formatLog(level, message, data = {}) {
  return JSON.stringify({
    timestamp: new Date().toISOString(),
    level,
    message,
    ...data,
  });
}

const logger = {
  error: (msg, data) => {
    if (currentLevel >= LOG_LEVELS.ERROR) {
      console.error(formatLog('ERROR', msg, data));
    }
  },
  warn: (msg, data) => {
    if (currentLevel >= LOG_LEVELS.WARN) {
      console.warn(formatLog('WARN', msg, data));
    }
  },
  info: (msg, data) => {
    if (currentLevel >= LOG_LEVELS.INFO) {
      console.log(formatLog('INFO', msg, data));
    }
  },
  debug: (msg, data) => {
    if (currentLevel >= LOG_LEVELS.DEBUG) {
      console.log(formatLog('DEBUG', msg, data));
    }
  },
};

module.exports = logger;
