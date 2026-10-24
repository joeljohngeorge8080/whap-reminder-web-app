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
