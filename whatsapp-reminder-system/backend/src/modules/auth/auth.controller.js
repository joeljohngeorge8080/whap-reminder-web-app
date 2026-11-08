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
