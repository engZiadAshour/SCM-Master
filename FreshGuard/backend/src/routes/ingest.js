const express = require('express');
const multer = require('multer');
const path = require('path');
const { AppError } = require('../middleware/validate');
const { asyncHandler } = require('../middleware/validate');
const controller = require('../controllers/ingestController');

const router = express.Router();
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024, files: 1 },
  fileFilter(req, file, callback) {
    const extension = path.extname(file.originalname).toLowerCase();
    const valid = ['.jpg', '.jpeg', '.png'].includes(extension) &&
      ['image/jpeg', 'image/png'].includes(file.mimetype);
    if (!valid) return callback(new AppError(400, 'Only JPG and PNG images are allowed'));
    callback(null, true);
  }
});
const videoUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 50 * 1024 * 1024, files: 1 },
  fileFilter(req, file, callback) {
    const extension = path.extname(file.originalname).toLowerCase();
    const validExtensions = ['.mp4', '.mov', '.avi', '.mkv'];
    const validMimeTypes = [
      'video/mp4',
      'video/quicktime',
      'video/x-msvideo',
      'video/avi',
      'video/x-matroska',
      'application/octet-stream'
    ];
    if (!validExtensions.includes(extension) || !validMimeTypes.includes(file.mimetype)) {
      return callback(new AppError(400, 'Only MP4, MOV, AVI, or MKV videos are supported'));
    }
    callback(null, true);
  }
});

router.post('/inspection', upload.single('image'), controller.createInspection);
router.post('/analyze', upload.single('image'), asyncHandler(controller.createAndAnalyzeInspection));
router.post('/analyze-video', videoUpload.single('video'), asyncHandler(controller.createVideoAnalysis));
router.get('/video-jobs/:jobId', asyncHandler(controller.getVideoAnalysisStatus));
router.post('/inspections/batch', controller.createInspectionBatch);

module.exports = router;
