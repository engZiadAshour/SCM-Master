const queries = require('../db/queries');
const agentService = require('../services/agentService');
const {
  AppError, boundedLimit, dateText, queryFilters, requiredText, requireObject
} = require('../middleware/validate');

function overview(req, res) {
  res.json(queries.getOverview());
}

function inspections(req, res) {
  res.json({
    inspections: queries.queryInspections({
      ...queryFilters(req.query),
      limit: boundedLimit(req.query.limit)
    })
  });
}

function stats(req, res) {
  res.json(queries.queryStats(queryFilters(req.query)));
}

function logAgent(req, res) {
  requireObject(req.body, 'Request body');
  const question = requiredText(req.body.question, 'question');
  const answer = requiredText(req.body.answer, 'answer');
  const id = queries.insertAgentLog({ question, answer, createdAt: new Date().toISOString() });
  res.status(201).json({ id });
}

function askAgent(req, res) {
  requireObject(req.body, 'Request body');
  const question = requiredText(req.body.question, 'question');
  if (question.length > 500) throw new AppError(400, 'question must be 500 characters or fewer');
  const filters = queryFilters(req.body);
  if (!filters.from && !filters.to && /(\btoday\b|\btoday's\b|النهارده|اليوم)/i.test(question)) {
    const timeZone = process.env.FRESHGUARD_TIME_ZONE || 'Africa/Cairo';
    const now = new Date();
    const parts = new Intl.DateTimeFormat('en-CA', {
      timeZone, year: 'numeric', month: '2-digit', day: '2-digit'
    }).formatToParts(now);
    const date = Object.fromEntries(parts.map((part) => [part.type, part.value]));
    const localDate = `${date.year}-${date.month}-${date.day}`;
    const zonePart = new Intl.DateTimeFormat('en-US', {
      timeZone, timeZoneName: 'shortOffset'
    }).formatToParts(now).find((part) => part.type === 'timeZoneName')?.value || 'GMT';
    const offsetMatch = zonePart.match(/^GMT([+-])(\d{1,2})(?::(\d{2}))?$/);
    const offset = offsetMatch
      ? `${offsetMatch[1]}${offsetMatch[2].padStart(2, '0')}:${offsetMatch[3] || '00'}`
      : 'Z';
    filters.from = new Date(`${localDate}T00:00:00${offset}`).toISOString();
    filters.to = new Date(`${localDate}T23:59:59.999${offset}`).toISOString();
    filters.period_label = `today (${localDate}, ${timeZone})`;
  }
  res.json(agentService.ask({ question, filters }));
}

function agentLogs(req, res) {
  res.json({ logs: queries.getAgentLogs(boundedLimit(req.query.limit, 100, 500)) });
}

module.exports = { overview, inspections, stats, logAgent, askAgent, agentLogs };
