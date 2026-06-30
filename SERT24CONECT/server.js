// 1. أهم سطر: تحميل المتغيرات البيئية قبل أي شيء آخر
require('dotenv').config();

const express = require('express');
const cors = require('cors');

// استيراد ملف الداتابيز (الذي يحتوي على الـ Pool)
const db = require('./config/db');

// استيراد ملفات التوجيه (Routes)
const authRoutes = require('./routes/authRoutes');
const transferRoutes = require('./routes/transferRoutes');
const operationsRoutes = require('./routes/operationsRoutes');
const executionRoutes = require('./routes/executionRoutes');

const app = express();
const PORT = process.env.PORT || 3024;

// 2. إعدادات الـ Middleware
app.use(cors()); // السماح بالاتصال من الخارج (Frontend)
app.use(express.json()); // السماح بقراءة JSON في الطلبات

// 3. تعريف الروابط (Endpoints)
app.use('/api/auth', authRoutes);           // روابط المصادقة
app.use('/api/transfer', transferRoutes);   // روابط تحويل الرواتب
app.use('/api/operations', operationsRoutes); // روابط العمليات
 
app.use('/api/execute', executionRoutes);
// 4. دالة تشغيل السيرفر
async function startServer() {
    try {
        console.log("⏳ Initializing Database Pool...");
        
        // خطوة 1: تهيئة الاتصال بقاعدة البيانات (إنشاء الـ Pool)
        await db.initialize();

        // خطوة 2: تشغيل السيرفر بعد نجاح الاتصال
        app.listen(PORT, () => {
            console.log(`🚀 Server is running on http://localhost:${PORT}`);
            console.log(`📡 Ready to accept requests...`);
        });

    } catch (err) {
        console.error("❌ Failed to start the server due to DB error:");
        console.error(err);
        process.exit(1); // إيقاف العملية في حال فشل الاتصال
    }
}

// تشغيل الدالة
startServer();

// 5. التعامل مع إغلاق السيرفر بشكل نظيف (Graceful Shutdown)
// هذه الدالة تغلق الـ Pool عند إيقاف السيرفر بـ Ctrl+C أو عبر Docker

async function shutdown() {
    console.log('\n🛑 Shutting down server...');
    try {
        await db.close(); // إغلاق الـ Pool
        console.log('✅ Database connection closed.');
        process.exit(0);
    } catch (err) {
        console.error('❌ Error during shutdown:', err);
        process.exit(1);
    }
}

// الاستماع لإشارات الإغلاق من النظام
process.on('SIGINT', shutdown);  // عند الضغط على Ctrl+C
process.on('SIGTERM', shutdown); // عند الإيقاف من قبل مدير العمليات (مثل Docker)