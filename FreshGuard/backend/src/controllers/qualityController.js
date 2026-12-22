const queries = require('../db/queries');
const liveFeed = require('../services/liveFeedService');
const {
  AppError, boundedLimit, boundedOffset, dateText, optionalText, positiveId
} = require('../middleware/validate');

function listDefects(req, res) {
  const from = dateText(req.query.from, 'from', true);
  const to = dateText(req.query.to, 'to', true);
  const productType = optionalText(req.query.product_type, 'product_type');
  const defects = queries.getDefects({
    from, to, productType, limit: boundedLimit(req.query.limit, 100, 1000)
  }).map((row) => ({
    ...row,
    image_url: row.image_path
      ? `${req.protocol}://${req.get('host')}${row.image_path}`
      : null
  }));
  res.json({ defects });
}

function listAlerts(req, res) {
  res.json({ alerts: queries.getAlerts({ unread: false }) });
}

function listNeedsReview(req, res) {
  const inspections = queries.getNeedsReview({
    limit: boundedLimit(req.query.limit, 100, 1000),
    offset: boundedOffset(req.query.offset)
  }).map((row) => ({
    ...row,
    image_url: row.image_path
      ? `${req.protocol}://${req.get('host')}${row.image_path}`
      : null
  }));
  res.json({ inspections });
}

function readAlert(req, res) {
  const id = positiveId(req.params.id, 'id');
  if (!queries.markAlertRead(id)) throw new AppError(404, 'Alert not found');
  res.json({ id, is_read: true });
}

function defectsByType(req, res) {
  const from = dateText(req.query.from, 'from', true);
  const to = dateText(req.query.to, 'to', true);
  res.json({ defects_by_type: queries.getDefectsByType({ from, to }) });
}

function getInspection(req, res) {
  const id = positiveId(req.params.id, 'id');
  const inspection = queries.getInspection(id);
  if (!inspection) throw new AppError(404, 'Inspection not found');
  res.json({
    inspection: {
      ...inspection,
      image_url: inspection.image_path
        ? `${req.protocol}://${req.get('host')}${inspection.image_path}`
        : null
    }
  });
}

function submitReview(req, res) {
  const id = positiveId(req.params.id, 'id');
  const decision = req.body?.decision;
  if (!['accepted', 'rejected'].includes(decision)) {
    throw new AppError(400, "decision must be 'accepted' or 'rejected'");
  }
  const notes = optionalText(req.body?.notes, 'notes');
  if (notes && notes.length > 500) {
    throw new AppError(400, 'notes must be 500 characters or fewer');
  }
  const reviewedAt = new Date().toISOString();
  if (!queries.saveInspectionReview(id, { decision, notes, reviewedAt })) {
    const inspection = queries.getInspection(id);
    if (!inspection) throw new AppError(404, 'Inspection not found');
    throw new AppError(409, 'Inspection is not awaiting review');
  }
  liveFeed.publish('inspection.reviewed', queries.getInspection(id));
  res.json({
    inspection_id: id,
    review_status: decision,
    review_decision: decision,
    reviewer_notes: notes,
    reviewed_at: reviewedAt
  });
}

module.exports = {
  listDefects, listAlerts, listNeedsReview, readAlert, defectsByType, getInspection,
  submitReview
};
