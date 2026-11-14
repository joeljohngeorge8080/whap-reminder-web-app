function parseCommand(messageText) {
  const msg = messageText.trim().toUpperCase();

  if (/^(DONE|COMPLETE|YES)$/.test(msg)) {
    return { action: 'DONE', description: 'Mark reminder as complete' };
  }

  const snoozeMatch = msg.match(/^SNOOZE\s+(\d+)(?:\s*(MINS?|MINUTES?|HOURS?|H))?$/);
  if (snoozeMatch) {
    const value = parseInt(snoozeMatch[1], 10);
    const unit = snoozeMatch[2] || 'MIN';
    let minutes = value;
    if (unit.startsWith('H')) minutes = value * 60;

    // Reject zero and anything beyond 7 days: avoids invalid dates downstream
    if (!Number.isSafeInteger(minutes) || minutes < 1 || minutes > 10080) {
      return { action: 'UNKNOWN', description: 'Unknown command' };
    }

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
