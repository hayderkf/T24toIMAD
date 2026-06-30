// backend/routes/executionRoutes.js
const express = require('express');
const executionRoutes = express.Router();
const multer = require('multer');
const path = require('path');

// إعداد مكان حفظ الملفات المؤقت
const upload = multer({ dest: 'uploads/' });
 
// استيراد الكنترولرات
const paidLeaveController = require('../controllers/execution/paidLeaveController');
const hafezController = require('../controllers/execution/hafezController'); // 🟢 كنترولر الحافز الجديد
const executionController = require('../controllers/executionController'); // 🟢 استيراد الكنترولر العام الذي كتبناه
// تعريف الراوت: POST /api/execute/PAID_LEAVE
executionRoutes.post('/PAID_LEAVE', upload.single('file'), paidLeaveController.executePaidLeave);
// تعريف الراوت: POST /api/execute/HAFEZ (قراءة مباشرة من جدول DB — بلا رفع ملف)
executionRoutes.post('/HAFEZ', hafezController.executeHafez);
executionRoutes.post('/:opCode', executionController.executeOperation);
module.exports = executionRoutes;