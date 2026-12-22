const Database = require('better-sqlite3');
const path = require('path');

const backendPath = path.resolve(process.cwd(), process.env.DB_PATH || './data/freshguard.db');
const distributedPath = path.resolve(
  process.env.FRESHGUARD_DS_DB_PATH ||
  path.resolve(process.cwd(), '..', 'distributed_systems', 'freshguard.db')
);

const backend = new Database(backendPath);
const distributed = new Database(distributedPath, { readonly: true });
backend.pragma('foreign_keys = ON');

function normalizeDecision(value) {
  const text = String(value || '').trim().toUpperCase();
  if (text.includes('ACCEPT')) return 'ACCEPT_BIN';
  if (text.includes('REJECT')) return 'REJECT_BIN';
  if (text.includes('WARNING') || text.includes('REVIEW')) return 'REVIEW_BIN';
  return null;
}

const transaction = backend.transaction(() => {
  let batch = backend.prepare(
    "SELECT id FROM batches WHERE status = 'open' AND line_id = 1 ORDER BY id DESC LIMIT 1"
  ).get();
  if (!batch) {
    const result = backend.prepare(`
      INSERT INTO batches (name, product_type, line_id, started_at, status)
      VALUES (?, NULL, 1, ?, 'open')
    `).run('Imported distributed history', '2026-11-14T23:26:10.127755Z');
    batch = { id: Number(result.lastInsertRowid) };
  }

  const insert = backend.prepare(`
    INSERT OR IGNORE INTO inspections
      (inspection_id, batch_id, product_type, status, confidence, defect_type, line_id,
       captured_at, needs_review, model_version, review_status)
    VALUES (?, ?, ?, ?, ?, NULL, 1, ?, ?, ?, ?)
  `);

  let imported = 0;
  let duplicates = 0;
  const rows = distributed.prepare('SELECT * FROM inspections ORDER BY id ASC').all();

  for (const row of rows) {
    const decision = normalizeDecision(row.decision);
    if (!decision) continue;
    const status = decision === 'REJECT_BIN' ? 'defective' : 'good';
    const needsReview = decision === 'REVIEW_BIN' ? 1 : 0;
    const confidence = row.freshness_score == null
      ? null
      : Math.max(0, Math.min(1, Number(row.freshness_score) / 100));
    const capturedAt = row.timestamp || '2026-11-14T23:26:10Z';
    const sourceId = row.inspection_id
      ? String(row.inspection_id)
      : `DS-HIST-${String(row.id).padStart(6, '0')}`;
    const result = insert.run(
      sourceId,
      batch.id,
      String(row.product_name || 'orange').trim().toLowerCase(),
      status,
      confidence,
      capturedAt,
      needsReview,
      'distributed-history-import-v1',
      needsReview ? 'pending_review' : 'not_required'
    );
    if (result.changes) imported += 1;
    else duplicates += 1;
  }

  backend.prepare(`
    UPDATE inspections
    SET status = 'good', review_status = 'pending_review'
    WHERE inspection_id LIKE 'DS-HIST-%' AND needs_review = 1
  `).run();

  return { imported, duplicates, total: rows.length };
});

const result = transaction();
console.log(JSON.stringify(result));
distributed.close();
backend.close();
