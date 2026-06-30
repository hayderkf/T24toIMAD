const express = require('express');
const operationsRoutes = express.Router();
const operationsController = require('../controllers/operationsController');
const { authenticateToken } = require('../utils/security');
const checkRole = require('../utils/roleMiddleware');


// 1. التحقق من التوكن لجميع الروابط (يجب أن يكون مسجلاً فقط)
operationsRoutes.use(authenticateToken);

// // جميع هذه الروابط محمية (للأدمن فقط)
// operationsRoutes.use(authenticateToken, checkRole(['ADMIN']));

operationsRoutes.get('/', operationsController.getAllOperations);
operationsRoutes.post('/', operationsController.createOperation);
operationsRoutes.put('/:id', operationsController.updateOperation);
operationsRoutes.delete('/:id', operationsController.deleteOperation);

module.exports = operationsRoutes;