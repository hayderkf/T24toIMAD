require('dotenv').config();
const oracledb = require('oracledb');

// تفعيل استخراج النتائج كـ Objects (JSON) بدلاً من مصفوفات
oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;
// تفعيل الـ AutoCommit لتسهيل عمليات الإدخال والتعديل
oracledb.autoCommit = true;

/**
 * 1. دالة تهيئة الاتصال (تنشئ الـ Pool مرة واحدة عند بدء التشغيل)
 */
async function initialize() {
    try {
        await oracledb.createPool({
            user: process.env.DB_USER,      // SYSTEM
            password: process.env.DB_PASSWORD, // الباسورد
            connectString: process.env.DB_CONNECTION_STRING, // localhost:1521/FREE
            poolMin: 2,
            poolMax: 10,
            poolIncrement: 2
        });
        console.log('✅ Oracle Database Pool Started Successfully');
    } catch (err) {
        console.error('❌ Database Pool Creation Failed:', err);
        process.exit(1); // إيقاف السيرفر في حال فشل الاتصال
    }
}

/**
 * 2. دالة إغلاق الـ Pool (عند إيقاف السيرفر)
 */
async function close() {
    try {
        await oracledb.getPool().close(10);
        console.log('🔒 Oracle Database Pool Closed');
    } catch (err) {
        console.error('❌ Error closing pool:', err);
    }
}

/**
 * 3. دالة الحصول على اتصال مهيأ (مع ضبط السكيما)
 * هذه هي الدالة التي ستستخدمها في الـ Controllers
 */
async function getDBConnection() {
    try {
        // جلب اتصال من الـ Pool الذي أنشأناه في الأعلى
        const connection = await oracledb.getConnection();

        // قراءة اسم السكيما من ملف .env أو استخدام الافتراضي
        const schema = process.env.DB_SCHEMA || 'APP_ADMIN';

        // ضبط السكيما لهذه الجلسة فقط
        await connection.execute(`ALTER SESSION SET CURRENT_SCHEMA = ${schema}`);
        console.log("ALTER SESSION SET Successfully to schema:", schema);
        return connection;
    } catch (err) {
        console.error("❌ Failed to get connection from pool:", err);
        throw err;
    }
}

// تصدير الدوال والمكتبة لاستخدامها في الملفات الأخرى
module.exports = { 
    initialize, 
    close, 
    getDBConnection, 
    oracledb 
};