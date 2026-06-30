const express = require('express');
const transferRoutes = express.Router();
const transferController = require('../controllers/transferController');
const { authenticateToken } = require('../utils/security');
const checkPermission = require('../utils/permissionMiddleware');

// استخدام صلاحية العملية (OP_SALARY)
transferRoutes.post('/salary', 
    authenticateToken, 
    checkPermission('OP_SALARY'), 
    transferController.transferSalary
);

// هنا يمكنك إضافة المزيد من الروابط
// transferRoutes.post('/hr', authenticateToken, checkPermission('OP_HR'), transferController.transferHR);

module.exports = transferRoutes;