const express = require('express');
const authRoutes = express.Router();
const authController = require('../controllers/authController');
const { authenticateToken } = require('../utils/security');
const checkRole = require('../utils/roleMiddleware');

authRoutes.post('/login', authController.login);
authRoutes.post('/register', authenticateToken, checkRole(['ADMIN']), authController.register);
authRoutes.get('/users', authenticateToken, checkRole(['ADMIN']), authController.getAllUsers);
 
authRoutes.delete('/users/:id', authenticateToken, checkRole(['ADMIN']), authController.deleteUser);
authRoutes.put('/users/:id', authenticateToken, checkRole(['ADMIN']), authController.updateUser); // <-- تأكد من وجود هذا السطر للتعديل العام
 
// جلب قائمة العمليات المتاحة في النظام (لتعبئة الـ Checkboxes في الواجهة)
authRoutes.get('/operations', authenticateToken, checkRole(['ADMIN']), authController.getAllOperations);

// تحديث صلاحيات مستخدم معين
authRoutes.put('/users/:id/operations', authenticateToken, checkRole(['ADMIN']), authController.updateUserOperations);
// أضف هذا السطر مع باقي الروابط في الملف
authRoutes.get('/users/:id/operations', authenticateToken, checkRole(['ADMIN']), authController.getUserOperations);
module.exports = authRoutes; 