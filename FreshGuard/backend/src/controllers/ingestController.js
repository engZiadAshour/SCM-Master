const fs = require('fs');
const path = require('path');
const { randomUUID } = require('crypto');
const queries = require('../db/queries');
const alertService = require('../services/alertService');
const liveFeed = require('../services/liveFeedService');
const {
  AppError, inspectionInput, positiveId, positiveInteger
} = require('../middleware/validate');

const AI_PREDICT_URL = process.env.AI_SERVICE_URL || 'http://localhost:8000/predict/image';
const AI_TIMEOUT_MS = Number(process.env.AI_SERVICE_TIMEOUT_MS || 30000);
const AI_VIDEO_URL = process.env.AI_VIDEO_SERVICE_URL ||
  new URL('/process_video', AI_PREDICT_URL).toString();
const AI_VIDEO_TIMEOUT_MS = Number(process.env.AI_VIDEO_TIMEOUT_MS || AI_TIMEOUT_MS);
const videoJobMetadata = new Map();

function resolveBatch(inspection) {
  if (inspection.batch_id) {
    if (!queries.getBatchById(inspection.batch_id)) {
      throw new AppError(400, `batch_id ${inspection.batch_id} does not exist`);
    }
    return inspection.batch_id;
  }
  const openBatch = queries.getOpenBatch(inspection.line_id);
  if (openBatch) return openBatch.id;
  return queries.createBatch({
    name: `Line ${inspection.line_id} ${inspection.captured_at}`,
    productType: inspection.product_type,
    lineId: inspection.line_id,
    startedAt: inspection.captured_at
  });
}

function saveImage(file) {
  if (!file) return null;
  const extension = path.extname(file.originalname).toLowerCase();
  const fileName = `${randomUUID()}${extension}`;
  const uploadDirectory = path.resolve(process.cwd(), 'uploads');
  fs.mkdirSync(uploadDirectory, { recursive: true });
  fs.writeFileSync(path.join(uploadDirectory, fileName), file.buffer);
  return `/uploads/${fileName}`;
}

function removeSavedImage(imagePath) {
  if (!imagePath) return;
  const uploadDirectory = path.resolve(process.cwd(), 'uploads');
  const filePath = path.join(uploadDirectory, path.basename(imagePath));
  if (path.dirname(filePath) === uploadDirectory && fs.existsSync(filePath)) {
    fs.unlinkSync(filePath);
  }
}

function createOrGetInspection(inspection, file) {
  let existing = inspection.inspection_id &&
    queries.getInspectionBySourceId(inspection.inspection_id);
  if (existing) {
    if (!existing.image_path && file) {
      const imagePath = saveImage(file);
      if (!queries.setInspectionImageIfMissing(existing.id, imagePath)) removeSavedImage(imagePath);
    }
    return { id: existing.id, inspection: queries.getInspection(existing.id), created: false };
  }

  inspection.batch_id = resolveBatch(inspection);
  const imagePath = saveImage(file);
  inspection.image_path = imagePath;
  const inserted = queries.insertInspectionResult(inspection);
  const id = inserted.id;
  let stored = queries.getInspection(id);
  if (imagePath && stored.image_path !== imagePath) {
    if (queries.setInspectionImageIfMissing(id, imagePath)) {
      stored = queries.getInspection(id);
    } else {
      removeSavedImage(imagePath);
      stored = queries.getInspection(id);
    }
  }
  return { id, inspection: stored, created: inserted.created };
}

function createInspection(req, res) {
  const inspection = inspectionInput(req.body);
  const result = createOrGetInspection(inspection, req.file);
  if (result.created) {
    alertService.checkNeedsReview(result.id, result.inspection);
    alertService.checkBatch(result.inspection.batch_id);
    liveFeed.publish('inspection.created', result.inspection);
  }
  res.status(result.created ? 201 : 200).json({ id: result.id });
}

async function createAndAnalyzeInspection(req, res) {
  if (!req.file) throw new AppError(400, 'image is required');
  const inspectionId = req.get('X-Idempotency-Key') || randomUUID();
  if (inspectionId.length > 100) throw new AppError(400, 'X-Idempotency-Key must be 100 characters or fewer');
  const existing = queries.getInspectionBySourceId(inspectionId);
  if (existing) {
    if (!existing.image_path) {
      const imagePath = saveImage(req.file);
      if (!queries.setInspectionImageIfMissing(existing.id, imagePath)) removeSavedImage(imagePath);
    }
    return res.status(200).json({
      id: existing.id,
      inspection: queries.getInspection(existing.id)
    });
  }

  const capturedAt = new Date().toISOString();
  const form = new FormData();
  form.append('file', new Blob([req.file.buffer], { type: req.file.mimetype }), req.file.originalname);
  form.append('product_type', String(req.body.product_type || ''));
  form.append('inspection_id', inspectionId);
  form.append('captured_at', capturedAt);

  let response;
  try {
    response = await fetch(AI_PREDICT_URL, {
      method: 'POST',
      body: form,
      signal: AbortSignal.timeout(AI_TIMEOUT_MS)
    });
  } catch (error) {
    const status = error.name === 'TimeoutError' ? 504 : 503;
    throw new AppError(status, `AI service unavailable: ${error.message}`);
  }
  const prediction = await response.json().catch(() => ({}));
  if (!response.ok) {
    const message = prediction.detail || prediction.error || `AI service returned HTTP ${response.status}`;
    throw new AppError(response.status === 400 ? 422 : response.status === 503 ? 503 : 502, message);
  }

  const inspection = inspectionInput({
    inspection_id: inspectionId,
    product_type: prediction.product_type,
    status: prediction.status,
    confidence: prediction.confidence,
    defect_type: prediction.defect_type,
    line_id: req.body.line_id || process.env.DEFAULT_LINE_ID || '1',
    captured_at: prediction.captured_at || capturedAt,
    batch_id: req.body.batch_id,
    needs_review: prediction.needs_review,
    size_category: prediction.size_category,
    model_version: prediction.model_version
  });
  const result = createOrGetInspection(inspection, req.file);
  if (result.created) {
    alertService.checkNeedsReview(result.id, result.inspection);
    alertService.checkBatch(result.inspection.batch_id);
    liveFeed.publish('inspection.created', result.inspection);
  }
  res.status(result.created ? 201 : 200).json({
    id: result.id,
    inspection: result.inspection
  });
}

function aiErrorMessage(payload, status) {
  return payload.detail || payload.error || `AI service returned HTTP ${status}`;
}

async function requestVideoService(url, options = {}) {
  let response;
  try {
    response = await fetch(url, {
      ...options,
      signal: AbortSignal.timeout(AI_VIDEO_TIMEOUT_MS)
    });
  } catch (error) {
    const status = error.name === 'TimeoutError' ? 504 : 503;
    throw new AppError(status, `AI video service unavailable: ${error.message}`);
  }

  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    const status = response.status === 404 ? 404 :
      response.status === 400 ? 422 :
        response.status === 503 ? 503 : 502;
    throw new AppError(status, aiErrorMessage(payload, response.status));
  }
  if (!payload || typeof payload !== 'object' || Array.isArray(payload)) {
    throw new AppError(502, 'AI video service returned an invalid response');
  }
  return payload;
}

async function createVideoAnalysis(req, res) {
  if (!req.file) throw new AppError(400, 'video is required');

  const productType = String(req.body.product_type || 'orange').trim().toLowerCase();
  if (productType !== 'orange') {
    throw new AppError(422, 'Video analysis currently supports orange only');
  }
  const lineId = positiveInteger(
    req.body.line_id || process.env.DEFAULT_LINE_ID || '1',
    'line_id'
  );
  const batchId = positiveId(req.body.batch_id, 'batch_id');
  if (batchId && !queries.getBatchById(batchId)) {
    throw new AppError(400, `batch_id ${batchId} does not exist`);
  }

  const form = new FormData();
  form.append(
    'video',
    new Blob([req.file.buffer], { type: req.file.mimetype || 'application/octet-stream' }),
    path.basename(req.file.originalname)
  );

  const job = await requestVideoService(AI_VIDEO_URL, {
    method: 'POST',
    body: form
  });
  const jobId = typeof job.job_id === 'string' ? job.job_id : '';
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(jobId)) {
    throw new AppError(502, 'AI video service did not return a valid job ID');
  }

  videoJobMetadata.set(jobId, {
    productType,
    lineId,
    batchId,
    savedInspections: null
  });
  if (videoJobMetadata.size > 500) {
    videoJobMetadata.delete(videoJobMetadata.keys().next().value);
  }

  res.status(202).json({
    job_id: jobId,
    stage: job.status || 'queued',
    product_type: productType
  });
}

async function persistVideoResults(jobId, metadata) {
  if (metadata.savedInspections !== null) return metadata.savedInspections;

  const url = new URL(`/output/${jobId}/results.json`, AI_VIDEO_URL);
  const payload = await requestVideoService(url);
  if (!Array.isArray(payload.crossed_fruits)) {
    throw new AppError(502, 'AI video results do not contain crossed_fruits');
  }

  let savedInspections = 0;
  for (const [index, fruit] of payload.crossed_fruits.entries()) {
    if (!fruit || typeof fruit !== 'object' || Array.isArray(fruit)) {
      throw new AppError(502, 'AI video results contain an invalid fruit record');
    }
    const fruitId = String(fruit.fruit_id ?? index);
    if (!/^[a-zA-Z0-9_-]{1,50}$/.test(fruitId)) {
      throw new AppError(502, 'AI video results contain an invalid fruit ID');
    }

    let inspection;
    try {
      inspection = inspectionInput({
        inspection_id: `video:${jobId}:${fruitId}`,
        product_type: fruit.product_type || metadata.productType || 'orange',
        status: fruit.status,
        confidence: fruit.confidence,
        defect_type: fruit.defect_type,
        line_id: metadata.lineId || 1,
        captured_at: fruit.captured_at || new Date().toISOString(),
        batch_id: metadata.batchId,
        needs_review: fruit.needs_review,
        size_category: fruit.size_category,
        model_version: fruit.model_version
      });
    } catch (error) {
      if (error instanceof AppError) {
        throw new AppError(502, `AI video result is invalid: ${error.message}`);
      }
      throw error;
    }

    const result = createOrGetInspection(inspection, null);
    if (result.created) {
      alertService.checkNeedsReview(result.id, result.inspection);
      alertService.checkBatch(result.inspection.batch_id);
      liveFeed.publish('inspection.created', result.inspection);
    }
    savedInspections++;
  }

  metadata.savedInspections = savedInspections;
  return savedInspections;
}

async function getVideoAnalysisStatus(req, res) {
  const jobId = req.params.jobId;
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(jobId)) {
    throw new AppError(400, 'job_id must be a UUID');
  }

  const statusUrl = new URL(`/status/${jobId}`, AI_VIDEO_URL);
  const status = await requestVideoService(statusUrl);
  if (status.job_id !== jobId) {
    throw new AppError(502, 'AI video service returned a mismatched job ID');
  }

  const metadata = videoJobMetadata.get(jobId) || {
    productType: 'orange',
    lineId: Number(process.env.DEFAULT_LINE_ID || 1),
    batchId: null,
    savedInspections: null
  };
  const savedInspections = status.stage === 'completed'
    ? await persistVideoResults(jobId, metadata)
    : null;
  videoJobMetadata.set(jobId, metadata);

  res.json({ ...status, saved_inspections: savedInspections });
}

function createInspectionBatch(req, res) {
  const items = Array.isArray(req.body) ? req.body : req.body && req.body.inspections;
  if (!Array.isArray(items) || items.length === 0) {
    throw new AppError(400, 'inspections must be a non-empty array');
  }
  const inspections = items.map((item) => inspectionInput(item));
  for (const inspection of inspections) inspection.batch_id = resolveBatch(inspection);
  const ids = queries.insertInspectionBatch(inspections);
  for (let index = 0; index < inspections.length; index++) {
    alertService.checkNeedsReview(ids[index], inspections[index]);
    alertService.checkBatch(inspections[index].batch_id);
    liveFeed.publish('inspection.created', queries.getInspection(ids[index]));
  }
  res.status(201).json({ ids, count: ids.length });
}

module.exports = {
  createInspection,
  createAndAnalyzeInspection,
  createVideoAnalysis,
  getVideoAnalysisStatus,
  createInspectionBatch
};
