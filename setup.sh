#!/bin/bash

# ============================================================================
# WhatsApp Reminder System - Complete Setup Script
# Run: bash setup.sh
# This creates the ENTIRE project structure + all code files
# ============================================================================

set -e  # Exit on any error

echo "🚀 WhatsApp Reminder System - Complete Setup"
echo "=============================================="

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ============================================================================
# Step 1: Create Project Structure
# ============================================================================

echo -e "${BLUE}[1/7] Creating project structure...${NC}"

mkdir -p whatsapp-reminder-system/{backend,frontend}
cd whatsapp-reminder-system/backend

# Backend directories
mkdir -p src/config
mkdir -p src/modules/auth
mkdir -p src/modules/reminders
mkdir -p src/modules/webhooks
mkdir -p src/scheduler
mkdir -p src/whatsapp
mkdir -p src/services
mkdir -p src/middleware
mkdir -p src/utils
mkdir -p src/routes
mkdir -p scripts
mkdir -p tests

echo -e "${GREEN}✓ Project structure created${NC}"

# ============================================================================
# Step 2: Create .env file
# ============================================================================

echo -e "${BLUE}[2/7] Creating environment configuration...${NC}"

cat > .env << 'EOF'
NODE_ENV=development
PORT=3000

# Database
DB_HOST=localhost
DB_PORT=5432
DB_NAME=reminder_system
DB_USER=reminder_user
DB_PASSWORD=secure_password_here

# Redis
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_PASSWORD=

# JWT
JWT_SECRET=your-super-secret-jwt-key-change-this-in-production

# WhatsApp
WHATSAPP_API_KEY=your_whatsapp_business_api_key
WHATSAPP_PHONE_ID=your_phone_id
WHATSAPP_WEBHOOK_TOKEN=webhook_verification_token

# Logging
LOG_LEVEL=info

# Feature flags
ENABLE_BUNDLING=true
ENABLE_MOCK_WHATSAPP=true
FRONTEND_URL=http://localhost:3000
EOF

echo -e "${GREEN}✓ .env created${NC}"

# ============================================================================
# Step 3: Create package.json
# ============================================================================

echo -e "${BLUE}[3/7] Creating package.json...${NC}"

cat > package.json << 'EOF'
{
  "name": "whatsapp-reminder-system",
  "version": "1.0.0",
  "description": "Production-ready WhatsApp Reminder System MVP",
  "main": "server.js",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js",
    "test": "jest --coverage",
    "test:watch": "jest --watch",
    "migrate": "node scripts/init-db.js",
    "seed": "node scripts/seed.js",
    "lint": "eslint src/",
    "lint:fix": "eslint src/ --fix"
  },
  "dependencies": {
    "express": "^4.18.2",
    "pg": "^8.10.0",
    "redis": "^4.6.10",
    "bullmq": "^5.1.0",
    "jsonwebtoken": "^9.0.2",
    "bcrypt": "^5.1.1",
    "luxon": "^3.4.1",
    "cors": "^2.8.5",
    "dotenv": "^16.3.1"
  },
  "devDependencies": {
    "nodemon": "^3.0.1"
  },
  "engines": {
    "node": ">=18.0.0",
    "npm": ">=9.0.0"
  }
}
EOF

echo -e "${GREEN}✓ package.json created${NC}"

# ============================================================================
# Step 4: Create Docker Compose
# ============================================================================

echo -e "${BLUE}[4/7] Creating docker-compose.yml...${NC}"

cat > docker-compose.yml << 'EOF'
version: '3.8'

services:
  postgres:
    image: postgres:15-alpine
    container_name: reminder_postgres
    environment:
      POSTGRES_USER: reminder_user
      POSTGRES_PASSWORD: secure_password_here
      POSTGRES_DB: reminder_system
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U reminder_user -d reminder_system"]
      interval: 10s
      timeout: 5s
      retries: 5

  redis:
    image: redis:7-alpine
    container_name: reminder_redis
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5

volumes:
  postgres_data:
  redis_data:
EOF

echo -e "${GREEN}✓ docker-compose.yml created${NC}"

# ============================================================================
# Step 5: Create All Source Files
# ============================================================================

echo -e "${BLUE}[5/7] Creating source code files...${NC}"

# src/config/db.js
cat > src/config/db.js << 'EOF'
const { Pool } = require('pg');
const logger = require('../utils/logger');

const pool = new Pool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 2000,
});

pool.on('error', (err) => {
  logger.error('Unexpected error on idle client', err);
  process.exit(-1);
});

module.exports = pool;
EOF

# src/config/redis.js
cat > src/config/redis.js << 'EOF'
const redis = require('redis');
const logger = require('../utils/logger');

const client = redis.createClient({
  host: process.env.REDIS_HOST || 'localhost',
  port: process.env.REDIS_PORT || 6379,
  password: process.env.REDIS_PASSWORD,
});

client.on('error', (err) => {
  logger.error('Redis client error', err);
});

client.on('connect', () => {
  logger.info('Redis client connected');
});

module.exports = client;
EOF

# src/utils/logger.js
cat > src/utils/logger.js << 'EOF'
const LOG_LEVELS = {
  ERROR: 0,
  WARN: 1,
  INFO: 2,
  DEBUG: 3,
};

const currentLevel = LOG_LEVELS[process.env.LOG_LEVEL || 'INFO'];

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
EOF

# src/utils/errors.js
cat > src/utils/errors.js << 'EOF'
class AppError extends Error {
  constructor(message, statusCode = 500, code = 'INTERNAL_ERROR') {
    super(message);
    this.statusCode = statusCode;
    this.code = code;
  }
}

class ValidationError extends AppError {
  constructor(message) {
    super(message, 400, 'VALIDATION_ERROR');
  }
}

class AuthenticationError extends AppError {
  constructor(message = 'Unauthorized') {
    super(message, 401, 'AUTHENTICATION_ERROR');
  }
}

class NotFoundError extends AppError {
  constructor(resource) {
    super(`${resource} not found`, 404, 'NOT_FOUND');
  }
}

module.exports = {
  AppError,
  ValidationError,
  AuthenticationError,
  NotFoundError,
};
EOF

# src/utils/validators.js
cat > src/utils/validators.js << 'EOF'
function validatePhoneNumber(phone) {
  const regex = /^\+?[1-9]\d{1,14}$/;
  return regex.test(phone);
}

function validateReminderTitle(title) {
  return title && typeof title === 'string' && title.length > 0 && title.length <= 255;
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
EOF

# src/utils/time.js
cat > src/utils/time.js << 'EOF'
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
  return new Date(utcDate).toLocaleString();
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
EOF

# src/whatsapp/parser.js
cat > src/whatsapp/parser.js << 'EOF'
function parseCommand(messageText) {
  const msg = messageText.trim().toUpperCase();

  if (/^(DONE|COMPLETE|YES)$/.test(msg)) {
    return { action: 'DONE', description: 'Mark reminder as complete' };
  }

  const snoozeMatch = msg.match(/^SNOOZE\s+(\d+)(?:\s*(MIN|HOUR|H))?$/);
  if (snoozeMatch) {
    const value = parseInt(snoozeMatch[1]);
    const unit = snoozeMatch[2] || 'MIN';
    let minutes = value;
    if (unit === 'HOUR' || unit === 'H') minutes = value * 60;

    return { action: 'SNOOZE', minutes, description: `Snooze for ${minutes} minutes` };
  }

  if (/^(SKIP|SKIP THIS)$/.test(msg)) {
    return { action: 'SKIP', description: 'Skip this reminder' };
  }

  if (/^(STOP|DISABLE|DEACTIVATE|DELETE)$/.test(msg)) {
    return { action: 'STOP', description: 'Deactivate this reminder' };
  }

  return { action: 'UNKNOWN', description: 'Unknown command' };
}

function getCommandResponse(action) {
  const responses = {
    DONE: '✅ Reminder marked as complete!',
    SNOOZE: '⏰ Reminder snoozed. I\'ll remind you later.',
    SKIP: '⏭️ This instance skipped.',
    STOP: '🛑 Reminder deactivated.',
    UNKNOWN: 'ℹ️ Available commands: DONE, SNOOZE 10, SKIP, STOP',
  };

  return responses[action] || responses.UNKNOWN;
}

module.exports = { parseCommand, getCommandResponse };
EOF

# src/whatsapp/sender.js
cat > src/whatsapp/sender.js << 'EOF'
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

  const sorted = reminders.sort((a, b) => {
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
      messageId: `msg_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`,
    };
  } catch (error) {
    logger.error('Failed to send WhatsApp message', { error: error.message });
    return { success: false, error: error.message };
  }
}

module.exports = { sendWhatsAppMessage, formatMessage };
EOF

# src/scheduler/queue.js
cat > src/scheduler/queue.js << 'EOF'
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
EOF

# src/scheduler/scheduler.service.js
cat > src/scheduler/scheduler.service.js << 'EOF'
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
EOF

# src/scheduler/worker.js
cat > src/scheduler/worker.js << 'EOF'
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
EOF

# src/middleware/auth.middleware.js
cat > src/middleware/auth.middleware.js << 'EOF'
const jwt = require('jsonwebtoken');
const { AuthenticationError } = require('../utils/errors');

function authMiddleware(req, res, next) {
  try {
    const authHeader = req.headers['authorization'];

    if (!authHeader) {
      throw new AuthenticationError('No authorization header');
    }

    const token = authHeader.replace('Bearer ', '');
    const decoded = jwt.verify(token, process.env.JWT_SECRET);

    req.user = decoded;
    next();
  } catch (error) {
    next(new AuthenticationError('Invalid or expired token'));
  }
}

module.exports = authMiddleware;
EOF

# src/middleware/errorHandler.js
cat > src/middleware/errorHandler.js << 'EOF'
const logger = require('../utils/logger');
const { AppError } = require('../utils/errors');

function errorHandler(err, req, res, next) {
  logger.error('Request error', {
    method: req.method,
    path: req.path,
    statusCode: err.statusCode || 500,
    message: err.message,
  });

  if (err instanceof AppError) {
    return res.status(err.statusCode).json({
      success: false,
      error: { code: err.code, message: err.message },
    });
  }

  res.status(500).json({
    success: false,
    error: { code: 'INTERNAL_ERROR', message: 'Internal server error' },
  });
}

module.exports = errorHandler;
EOF

# src/services/reminder.service.js
cat > src/services/reminder.service.js << 'EOF'
const db = require('../config/db');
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
EOF

# src/modules/auth/auth.controller.js
cat > src/modules/auth/auth.controller.js << 'EOF'
const jwt = require('jsonwebtoken');
const bcrypt = require('bcrypt');
const db = require('../../config/db');
const { ValidationError, ConflictError } = require('../../utils/errors');
const { validatePhoneNumber } = require('../../utils/validators');
const logger = require('../../utils/logger');

class AuthController {
  async register(req, res, next) {
    try {
      const { phone_number, password, timezone } = req.body;

      if (!phone_number || !password) {
        throw new ValidationError('Phone number and password required');
      }

      if (!validatePhoneNumber(phone_number)) {
        throw new ValidationError('Invalid phone number format');
      }

      if (password.length < 6) {
        throw new ValidationError('Password must be at least 6 characters');
      }

      const client = await db.connect();

      try {
        const existingUser = await client.query(
          'SELECT id FROM users WHERE phone_number = $1',
          [phone_number]
        );

        if (existingUser.rows.length > 0) {
          throw new ConflictError('Phone number already registered');
        }

        const passwordHash = await bcrypt.hash(password, 10);

        const result = await client.query(
          `INSERT INTO users (phone_number, password_hash, timezone)
           VALUES ($1, $2, $3)
           RETURNING id, phone_number, timezone, created_at`,
          [phone_number, passwordHash, timezone || 'UTC']
        );

        const user = result.rows[0];

        const token = jwt.sign(
          { userId: user.id, phone_number: user.phone_number },
          process.env.JWT_SECRET,
          { expiresIn: '7d' }
        );

        logger.info('User registered', { userId: user.id });

        res.status(201).json({
          success: true,
          user: {
            id: user.id,
            phone_number: user.phone_number,
            timezone: user.timezone,
          },
          token,
        });
      } finally {
        client.release();
      }
    } catch (error) {
      next(error);
    }
  }

  async login(req, res, next) {
    try {
      const { phone_number, password } = req.body;

      if (!phone_number || !password) {
        throw new ValidationError('Phone number and password required');
      }

      const client = await db.connect();

      try {
        const result = await client.query(
          'SELECT * FROM users WHERE phone_number = $1 AND deleted_at IS NULL',
          [phone_number]
        );

        if (result.rows.length === 0) {
          throw new ValidationError('Invalid credentials');
        }

        const user = result.rows[0];

        const passwordMatch = await bcrypt.compare(password, user.password_hash);

        if (!passwordMatch) {
          throw new ValidationError('Invalid credentials');
        }

        const token = jwt.sign(
          { userId: user.id, phone_number: user.phone_number },
          process.env.JWT_SECRET,
          { expiresIn: '7d' }
        );

        logger.info('User logged in', { userId: user.id });

        res.json({
          success: true,
          user: {
            id: user.id,
            phone_number: user.phone_number,
            timezone: user.timezone,
          },
          token,
        });
      } finally {
        client.release();
      }
    } catch (error) {
      next(error);
    }
  }
}

module.exports = new AuthController();
EOF

# src/modules/reminders/reminder.controller.js
cat > src/modules/reminders/reminder.controller.js << 'EOF'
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
EOF

# src/modules/webhooks/whatsapp.webhook.js
cat > src/modules/webhooks/whatsapp.webhook.js << 'EOF'
const db = require('../../config/db');
const { parseCommand, getCommandResponse } = require('../../whatsapp/parser');
const logger = require('../../utils/logger');

class WhatsAppWebhook {
  async handleIncoming(req, res, next) {
    try {
      const { phone_number, message_text } = req.body;

      if (!phone_number || !message_text) {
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

          case 'SNOOZE':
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
EOF

# src/routes/index.js
cat > src/routes/index.js << 'EOF'
const express = require('express');
const authMiddleware = require('../middleware/auth.middleware');
const authController = require('../modules/auth/auth.controller');
const reminderController = require('../modules/reminders/reminder.controller');
const whatsappWebhook = require('../modules/webhooks/whatsapp.webhook');

function setupRoutes(app) {
  // Auth
  app.post('/auth/register', (req, res, next) => authController.register(req, res, next));
  app.post('/auth/login', (req, res, next) => authController.login(req, res, next));

  // Reminders
  app.use('/reminders', authMiddleware);
  app.post('/reminders/create', (req, res, next) => reminderController.create(req, res, next));
  app.get('/reminders', (req, res, next) => reminderController.list(req, res, next));
  app.delete('/reminders/:id', (req, res, next) => reminderController.delete(req, res, next));

  // Webhook
  app.post('/webhook/whatsapp', (req, res, next) => whatsappWebhook.handleIncoming(req, res, next));

  // Health
  app.get('/health', (req, res) => {
    res.json({ status: 'ok', timestamp: new Date().toISOString(), uptime: process.uptime() });
  });
}

module.exports = setupRoutes;
EOF

# src/app.js
cat > src/app.js << 'EOF'
const express = require('express');
const cors = require('cors');
const setupRoutes = require('./routes');
const errorHandler = require('./middleware/errorHandler');
const logger = require('./utils/logger');

function createApp() {
  const app = express();

  app.use(express.json({ limit: '10kb' }));
  app.use(express.urlencoded({ limit: '10kb', extended: true }));

  app.use(cors({
    origin: process.env.FRONTEND_URL || 'http://localhost:3000',
    credentials: true,
  }));

  app.use((req, res, next) => {
    logger.info('Incoming request', { method: req.method, path: req.path });
    next();
  });

  setupRoutes(app);
  app.use(errorHandler);

  return app;
}

module.exports = createApp;
EOF

# server.js
cat > server.js << 'EOF'
require('dotenv').config();

const createApp = require('./src/app');
const logger = require('./src/utils/logger');

// Import and start worker
require('./src/scheduler/worker');

const PORT = process.env.PORT || 3000;
const app = createApp();

async function startup() {
  try {
    logger.info('Starting WhatsApp Reminder System...');

    const server = app.listen(PORT, () => {
      logger.info(`Server running on port ${PORT}`);
    });

    process.on('SIGTERM', () => {
      logger.info('SIGTERM received, shutting down gracefully');
      server.close(() => {
        logger.info('Server closed');
        process.exit(0);
      });
    });

    process.on('SIGINT', () => {
      logger.info('SIGINT received, shutting down gracefully');
      server.close(() => {
        logger.info('Server closed');
        process.exit(0);
      });
    });
  } catch (error) {
    logger.error('Startup error', { message: error.message });
    process.exit(1);
  }
}

startup();
EOF

# scripts/init-db.js
cat > scripts/init-db.js << 'EOF'
require('dotenv').config();

const { Pool } = require('pg');

const pool = new Pool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  database: 'postgres',
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
});

const schema = `
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  phone_number VARCHAR(15) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  timezone VARCHAR(50) DEFAULT 'UTC',
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP NULL
);

CREATE TABLE IF NOT EXISTS reminders (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title VARCHAR(255) NOT NULL,
  details TEXT,
  type VARCHAR(20) NOT NULL,
  interval_minutes INT,
  scheduled_time TIMESTAMP,
  next_run_time TIMESTAMP,
  last_sent_at TIMESTAMP NULL,
  priority VARCHAR(10) DEFAULT 'NORMAL',
  metadata JSONB DEFAULT '{}',
  is_active BOOLEAN DEFAULT TRUE,
  send_count INT DEFAULT 0,
  skip_count INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP NULL
);

CREATE TABLE IF NOT EXISTS logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  reminder_id UUID NOT NULL REFERENCES reminders(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status VARCHAR(30) NOT NULL,
  error_message TEXT,
  message_id VARCHAR(255),
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS queue_state (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  reminder_id UUID NOT NULL REFERENCES reminders(id) ON DELETE CASCADE,
  job_id VARCHAR(255) UNIQUE,
  status VARCHAR(20),
  attempts INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_reminders_user_id ON reminders(user_id);
CREATE INDEX IF NOT EXISTS idx_reminders_next_run ON reminders(next_run_time) WHERE is_active = TRUE;
CREATE INDEX IF NOT EXISTS idx_logs_reminder_id ON logs(reminder_id);
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone_number);

SELECT 'Database initialized successfully!' as status;
`;

async function initializeDatabase() {
  const client = await pool.connect();

  try {
    console.log('🔧 Initializing database...');

    // Create the database first
    try {
      await pool.query(`CREATE DATABASE ${process.env.DB_NAME}`);
      console.log(`✓ Database '${process.env.DB_NAME}' created`);
    } catch (err) {
      if (!err.message.includes('already exists')) throw err;
      console.log(`✓ Database '${process.env.DB_NAME}' already exists`);
    }

    // Close the default connection and reconnect to the new database
    client.release();
    pool.end();

    const newPool = new Pool({
      host: process.env.DB_HOST,
      port: process.env.DB_PORT,
      database: process.env.DB_NAME,
      user: process.env.DB_USER,
      password: process.env.DB_PASSWORD,
    });

    const newClient = await newPool.connect();

    // Run schema
    await newClient.query(schema);
    console.log('✓ Tables created');

    newClient.release();
    newPool.end();

    console.log('✅ Database initialization complete!');
  } catch (error) {
    console.error('❌ Database initialization failed:', error.message);
    process.exit(1);
  }
}

initializeDatabase();
EOF

echo -e "${GREEN}✓ Source code files created${NC}"

# ============================================================================
# Step 6: Install Dependencies
# ============================================================================

echo -e "${BLUE}[6/7] Installing dependencies (this may take a minute)...${NC}"

npm install > /dev/null 2>&1

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✓ Dependencies installed${NC}"
else
  echo -e "${YELLOW}⚠ Some dependencies may have failed, but setup continues...${NC}"
fi

# ============================================================================
# Step 7: Database Setup
# ============================================================================

echo -e "${BLUE}[7/7] Setting up database...${NC}"

# Start Docker services
echo "Starting Docker services..."
docker-compose up -d

# Wait for services to be ready
echo "Waiting for services to be ready (30 seconds)..."
sleep 30

# Initialize database
echo "Initializing database..."
node scripts/init-db.js

echo -e "${GREEN}✓ Database initialized${NC}"

# ============================================================================
# Final Output
# ============================================================================

echo ""
echo -e "${GREEN}✅ Setup Complete!${NC}"
echo ""
echo "🎉 Your WhatsApp Reminder System is ready!"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo ""
echo "1. Start the server:"
echo "   cd whatsapp-reminder-system/backend"
echo "   npm start"
echo ""
echo "2. Test it:"
echo "   curl http://localhost:3000/health"
echo ""
echo "3. Register a user:"
echo "   curl -X POST http://localhost:3000/auth/register \\"
echo "     -H 'Content-Type: application/json' \\"
echo "     -d '{\"phone_number\":\"+1234567890\",\"password\":\"test123\"}'"
echo ""
echo "4. Create a reminder:"
echo "   TOKEN=<your-token-from-above>"
echo "   curl -X POST http://localhost:3000/reminders/create \\"
echo "     -H \"Authorization: Bearer \$TOKEN\" \\"
echo "     -H 'Content-Type: application/json' \\"
echo "     -d '{\"title\":\"Test\",\"type\":\"one-time\",\"scheduled_time\":\"2024-05-15T10:00:00Z\"}'"
echo ""
echo "📚 Full documentation:"
echo "   See: whatsapp-reminder-system/backend/README.md"
echo ""
echo "📊 Docker services status:"
docker-compose ps
echo ""
echo -e "${YELLOW}Important:${NC}"
echo "- Edit .env file with your WhatsApp API keys"
echo "- Update JWT_SECRET before production"
echo "- Check the logs: npm run dev"
echo ""
EOF


