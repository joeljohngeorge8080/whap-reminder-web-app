# whap-reminder-web-app

WhatsApp Reminder System: an Express API that stores reminders in PostgreSQL, schedules them with BullMQ on Redis, and handles WhatsApp replies (DONE, SNOOZE, SKIP, STOP) through a webhook.

## Quick start

1. Start PostgreSQL and Redis: `cd whatsapp-reminder-system/backend && docker compose up -d`
2. Install dependencies: `npm install`
3. Create the database schema: `npm run migrate`
4. Start the server: `npm start` (or `npm run dev` for auto-reload)
5. Check it is running: `curl http://localhost:3000/health`

Configuration is read from `backend/.env`.
