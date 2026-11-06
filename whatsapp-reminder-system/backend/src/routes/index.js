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
