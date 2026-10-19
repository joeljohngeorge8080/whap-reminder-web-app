const redis = require('redis');
const logger = require('../utils/logger');

const client = redis.createClient({
  socket: {
    host: process.env.REDIS_HOST || 'localhost',
    port: Number(process.env.REDIS_PORT) || 6379,
  },
  password: process.env.REDIS_PASSWORD,
});

client.on('error', (err) => {
  logger.error('Redis client error', err);
});

client.on('connect', () => {
  logger.info('Redis client connected');
});

module.exports = client;
