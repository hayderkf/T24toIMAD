const { getDBConnection } = require('../config/db'); // ✅ استيراد الاتصال الموحد
const Client = require('ssh2-sftp-client');
// exports.transferData = async (req, res) => {
//     // 1. جلب إعدادات العملية
//     const config = await getOperationConfig(req.body.opCode); 

//     let sourceData;

//     // 2. مرحلة القراءة (Extract) من المصدر
//     if (config.SRC_TYPE === 'DB') {
//         sourceData = await readFromLocalDB();
//     } else if (config.SRC_TYPE === 'SFTP') {
//         sourceData = await downloadFromSFTP(config.SRC_HOST, config.SRC_USER, ...);
//     } else if (config.SRC_TYPE === 'API') {
//         sourceData = await fetchFromAPI(config.SRC_PATH);
//     }

//     // 3. مرحلة الكتابة (Load) إلى الهدف
//     if (config.TGT_TYPE === 'SFTP') {
//         await uploadToSFTP(sourceData, config.TGT_HOST, ...);
//     } else if (config.TGT_TYPE === 'API') {
//         await postToAPI(sourceData, config.TGT_PATH, ...);
//     }

//     res.json({ message: "Transfer Complete" });
// };
// تحويل الرواتب
exports.transferSalary = async (req, res) => {
    let connection;
    const sftp = new Client();

    try {
        console.log("1. Starting Database Connection...");
        connection = await getDBConnection(); // سيقوم بضبط السكيما تلقائياً

        console.log("2. Fetching Data from Oracle...");
        
        // ملاحظة: تأكد أن جدول EMPLOYEES موجود داخل السكيما المحددة في .env
        // (APP_ADMIN.EMPLOYEES)
        const result = await connection.execute(
            `SELECT * FROM EMPLOYEES`
        );

        if (result.rows.length === 0) {
            return res.status(404).json({ message: 'No data found in EMPLOYEES table' });
        }

        // 3. تحويل البيانات إلى CSV
        console.log("3. Converting to CSV...");
        
        // بما أن البيانات تأتي كـ Object، نستخدم المفاتيح كأسماء للأعمدة
        const headers = Object.keys(result.rows[0]).join(',');
        const rows = result.rows.map(row => Object.values(row).join(','));
        const csvContent = headers + '\n' + rows.join('\n');

        // 4. الاتصال بـ SFTP ورفع الملف
        console.log("4. Connecting to SFTP...");
        await sftp.connect({
            host: process.env.SFTP_HOST,
            port: parseInt(process.env.SFTP_PORT) || 22,
            username: process.env.SFTP_USER,
            password: process.env.SFTP_PASSWORD,
        });

        const fileName = `salary_report_${Date.now()}.csv`;
        // يمكنك تغيير المسار حسب السيرفر الخاص بك
        const remotePath = `/Users/${process.env.SFTP_USER}/Documents/${fileName}`;

        console.log(`5. Uploading to ${remotePath}...`);
        await sftp.put(Buffer.from(csvContent), remotePath);

        res.json({ 
            success: true, 
            message: 'Salary transferred successfully 🚀', 
            path: remotePath 
        });

    } catch (err) {
        console.error("❌ Error:", err.message);
        res.status(500).json({ success: false, error: err.message });
    } finally {
        if (connection) await connection.close(); // إرجاع الاتصال للـ Pool
        try { await sftp.end(); } catch (e) {} // إغلاق اتصال SFTP
    }
};

// دالة HR (للمستقبل)
exports.transferHR = async (req, res) => {
    res.json({ message: "HR Transfer function coming soon..." });
};