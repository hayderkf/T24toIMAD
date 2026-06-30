// const fs = require('fs');
// const readline = require('readline');
// const { performance } = require('perf_hooks');

// exports.executePaidLeave = async (req, res) => {
//     if (!req.file) {
//         return res.status(400).json({ success: false, message: 'لم يتم رفع ملف!' });
//     }

//     const filePath = req.file.path;
    
//     // متغيرات الإحصائيات
//     const parsedRecords = [];
//     const errors = [];
//     let totalAmount = 0.0;
//     let totalLines = 0;
    
//     console.log(`🚀 بدء فحص ملف الإجازات...`);
//     const startTime = performance.now();

//     try {
//         const fileStream = fs.createReadStream(filePath);
//         const rl = readline.createInterface({
//             input: fileStream,
//             crlfDelay: Infinity
//         });

//         for await (const line of rl) {
//             const cleanLine = line.trim();
//             if (cleanLine.length === 0) continue;

//             totalLines++; // احتساب السطر سواء كان صحيحاً أم خاطئاً

//             // 1. فحص الطول
//             if (cleanLine.length !== 18) {
//                 errors.push(`سطر ${totalLines}: الطول غير صحيح (${cleanLine.length})`);
//                 continue; 
//             }

//             // 2. فحص المحتوى (أرقام فقط)
//             if (!/^\d+$/.test(cleanLine)) {
//                  errors.push(`سطر ${totalLines}: يحتوي على رموز غير رقمية`);
//                  continue;
//             }

//             try {
//                 // التحليل
//                 const accountStr = cleanLine.substring(0, 6);
//                 const accountNumber = parseInt(accountStr, 10);

//                 const amountStr = cleanLine.substring(6, 18);
//                 const integerPart = amountStr.substring(0, 9);
//                 const decimalPart = amountStr.substring(9, 12);
                
//                 const finalAmount = parseFloat(`${parseInt(integerPart, 10)}.${decimalPart}`);

//                 // إضافة للمجموع (نحسب المجموع حتى لو كان هناك أخطاء في أسطر أخرى لغرض العرض)
//                 totalAmount += finalAmount;

//                 parsedRecords.push({
//                     lineIndex: totalLines,
//                     accountNumber: accountNumber,
//                     amount: finalAmount
//                 });

//             } catch (err) {
//                 errors.push(`سطر ${totalLines}: خطأ فني - ${err.message}`);
//             }
//         }

//         const endTime = performance.now();
//         const durationMs = (endTime - startTime).toFixed(0);

//         // حذف الملف
//         if (fs.existsSync(filePath)) fs.unlinkSync(filePath);

//         // --- منطق الرفض أو القبول ---

//         if (errors.length > 0) {
//             // حالة الفشل: نعيد success: false ولكن مع كامل الإحصائيات للعرض
//             console.log(`❌ تم رفض الملف لوجود ${errors.length} أخطاء.`);
//             return res.json({
//                 success: false, 
//                 message: "تم رفض الملف: عذراً، الملف يحتوي على أخطاء ولا يمكن معالجته جزئياً.",
//                 stats: {
//                     totalLines: totalLines,
//                     validCount: parsedRecords.length, // كم سطر كان سليماً
//                     errorCount: errors.length,        // كم سطر كان خاطئاً
//                     totalAmount: totalAmount,         // مجموع المبالغ في الأسطر السليمة
//                     durationMs: durationMs
//                 },
//                 errors: errors // قائمة الأخطاء للعرض
//             });
//         }

//         // حالة النجاح
//         console.log(`✅ الملف سليم (${parsedRecords.length} سجل).`);
//         res.json({
//             success: true,
//             message: "تم التحقق بنجاح! الملف سليم وجاهز للمعالجة.",
//             stats: {
//                 totalLines: totalLines,
//                 validCount: parsedRecords.length,
//                 errorCount: 0,
//                 totalAmount: totalAmount,
//                 durationMs: durationMs
//             }
//         });

//     } catch (err) {
//         console.error("❌ Fatal Error:", err);
//         if (fs.existsSync(filePath)) fs.unlinkSync(filePath);
//         res.status(500).json({ success: false, message: `خطأ النظام: ${err.message}` });
//     }
// };

/*
const { getDBConnection } = require('../config/db');
const axios = require('axios');
const Client = require('ssh2-sftp-client');

exports.executeOperation = async (req, res) => {
    let connection;
    try {
        const { opCode } = req.params;
        const { isTestEnv } = req.body;
        // 🟢 تحديد الإجراء (PREVIEW للعرض، PREVIEW_FILE للمعاينة، EXECUTE للتنفيذ الفعلي)
        const action = req.body.action || 'EXECUTE'; 

        connection = await getDBConnection();

        // ==========================================
        // 1. جلب إعدادات العملية من قاعدة البيانات
        // ==========================================
        const opResult = await connection.execute(
            `SELECT * FROM APP_OPERATIONS WHERE OP_CODE = :code AND IS_ACTIVE = 1`,
            [opCode]
        );

        if (opResult.rows.length === 0) {
            return res.status(404).json({ success: false, message: 'العملية غير موجودة أو غير مفعلة.' });
        }

        const op = opResult.rows[0];

        // ==========================================
        // 2. جلب البيانات من المصدر (Database)
        // ==========================================
        let sourceData = [];
        
        if (op.SRC_TYPE === 'DB') {
            const tableName = isTestEnv === true || isTestEnv === 'true' ? op.SRC_TEST_PATH : op.SRC_PROD_PATH;
            
            if (!tableName) {
                return res.status(400).json({ success: false, message: 'اسم الجدول/الفيو غير محدد في إعدادات العملية.' });
            }

            try {
                const dataResult = await connection.execute(`SELECT * FROM ${tableName}`);
                sourceData = dataResult.rows;
            } catch (dbErr) {
                return res.status(500).json({ success: false, message: `خطأ في قراءة الجدول ${tableName}: ${dbErr.message}` });
            }
        } else if (op.SRC_TYPE === 'FILE') {
            return res.status(400).json({ success: false, message: 'هذا المسار مخصص لقواعد البيانات. الرجاء استخدام مسار رفع الملفات.' });
        }

        if (sourceData.length === 0) {
            return res.json({ success: false, message: 'لا توجد بيانات حالياً في المصدر لنقلها.' });
        }

        // ==========================================
        // 🆕 2.5 معالجة وتنسيق البيانات (Data Mapping for BRD)
        // ==========================================
        // دالة مساعدة لتحويل التاريخ إلى نسق DD/MM/YYYY
        const formatToDDMMYYYY = (dateVal) => {
            if (!dateVal) return '';
            const d = new Date(dateVal);
            if (isNaN(d.getTime())) return dateVal;
            return `${String(d.getDate()).padStart(2, '0')}/${String(d.getMonth() + 1).padStart(2, '0')}/${d.getFullYear()}`;
        };

        // تطبيق الهيكلية الصارمة الخاصة بعملية المشتريات (Fixed Assets)
        if (opCode === 'FIXED_ASSETS_PURE' ) {
            sourceData = sourceData.map(row => {
                return {
                    // هذا الترتيب سيُجبر الـ CSV على الالتزام به
                    BRCH_CODE: row.BRCH_CODE || '',
                    CATG_CODE: row.CATG_CODE || '',
                    // استبدال FAEL_INVOICE بالاسم المطلوب في الـ BRD (ووضع قيمة افتراضية إن كان فارغاً)
                    CATG_B_DESC: row.CATG_B_DESC || row.FAEL_INVOICE || 'xxx', 
                    SCAT_CODE: row.SCAT_CODE || '',
                    ACNT_NUM_PUR: row.ACNT_NUM_PUR || '',
                    ACNT_NUM_SUP: row.ACNT_NUM_SUP || '',
                    // تنسيق التاريخ المطلوب
                    FAEL_PURCHASE_DATE: formatToDDMMYYYY(row.FAEL_PURCHASE_DATE),
                    // ترك المبلغ كما هو لأن T24 يتعامل مع الأرقام الخام
                    SUM_FAEL_PUR_AMOUNT_LC: row.SUM_FAEL_PUR_AMOUNT_LC || ''
                };
            });
        } else {
            // تنسيق التواريخ فقط لباقي العمليات كإجراء وقائي
            sourceData = sourceData.map(row => {
                const newRow = {};
                for (let key in row) {
                    if (row[key] instanceof Date || (typeof row[key] === 'string' && row[key].includes('GMT'))) {
                        newRow[key] = formatToDDMMYYYY(row[key]);
                    } else {
                        newRow[key] = row[key];
                    }
                }
                return newRow;
            });
        }

        // ==========================================
        // 3. المرحلة الأولى: الاستعراض والإحصائيات (PREVIEW)
        // ==========================================
        if (action === 'PREVIEW') {
            let totalAmount = 0;
            let amountColumnFound = 'غير محدد';

            const firstRow = sourceData[0];
            const amountKey = Object.keys(firstRow).find(key => 
                key.toUpperCase().includes('AMOUNT') || 
                key.toUpperCase().includes('SALARY') || 
                key.toUpperCase().includes('VAL') ||
                key.toUpperCase().includes('TOTAL')
            );

            if (amountKey) {
                amountColumnFound = amountKey;
                totalAmount = sourceData.reduce((sum, row) => sum + (Number(row[amountKey]) || 0), 0);
            }

            return res.json({
                success: true,
                isPreview: true,
                message: "تم جلب البيانات وتنسيقها بنجاح.",
                summary: {
                    totalRecords: sourceData.length,
                    totalAmount: totalAmount,
                    amountColumn: amountColumnFound
                },
                sampleData: sourceData.slice(0, 3) 
            });
        }

        // ==========================================
        // 4. المرحلة الإضافية: معاينة الملف (PREVIEW_FILE)
        // ==========================================
        if (action === 'PREVIEW_FILE') {
            if (op.TGT_TYPE === 'SFTP') {
                // بما أننا قمنا بفلترة الأعمدة في الخطوة 2.5، الـ CSV سيخرج مرتباً تماماً!
                const headers = Object.keys(sourceData[0]).join(',');
                const csvRows = sourceData.map(row => Object.values(row).join(','));
                const fileContent = [headers, ...csvRows].join('\n');
                
                return res.json({
                    success: true,
                    message: "تم تكوين الملف للمعاينة.",
                    fileContent: fileContent, 
                    fileName: `${opCode}_preview.csv`
                });
            } else {
                return res.json({
                    success: true,
                    message: "البيانات التي سيتم إرسالها للـ API:",
                    fileContent: JSON.stringify(sourceData, null, 2),
                    fileName: 'payload.json'
                });
            }
        }

        // ==========================================
        // 5. المرحلة النهائية: التنفيذ الفعلي (EXECUTE)
        // ==========================================
        if (action === 'EXECUTE') {
            const tgtType = op.TGT_TYPE;
            
            const tgtHost = isTestEnv ? op.TGT_TEST_HOST : op.TGT_PROD_HOST;
            const tgtPort = isTestEnv ? op.TGT_TEST_PORT : op.TGT_PROD_PORT;
            const tgtUser = isTestEnv ? op.TGT_TEST_USER : op.TGT_PROD_USER;
            const tgtPass = isTestEnv ? op.TGT_TEST_PASS : op.TGT_PROD_PASS;
            const tgtPath = isTestEnv ? op.TGT_TEST_PATH : op.TGT_PROD_PATH; 

            if (tgtType === 'API') {
                try {
                    const response = await axios.post(tgtPath, {
                        operation: opCode,
                        count: sourceData.length,
                        data: sourceData
                    }, {
                        auth: tgtUser ? { username: tgtUser, password: tgtPass } : undefined
                    });

                    return res.json({ 
                        success: true, 
                        message: `تم إرسال ${sourceData.length} حركة بنجاح إلى T24 عبر API. رد النظام: ${response.statusText}`
                    });
                } catch (apiErr) {
                    return res.status(500).json({ success: false, message: `فشل الإرسال للـ API: ${apiErr.message}` });
                }
            } 
            
            else if (tgtType === 'SFTP') {
                const sftp = new Client();
                try {
                    await sftp.connect({
                        host: tgtHost,
                        port: tgtPort || 22,
                        username: tgtUser,
                        password: tgtPass
                    });

                    const headers = Object.keys(sourceData[0]).join(',');
                    const csvRows = sourceData.map(row => Object.values(row).join(','));
                    const fileContent = [headers, ...csvRows].join('\n');
                    
                    const fileName = `${opCode}_${new Date().getTime()}.csv`;
                    const remoteFilePath = `${tgtPath.endsWith('/') ? tgtPath : tgtPath + '/'}${fileName}`;

                    await sftp.put(Buffer.from(fileContent, 'utf-8'), remoteFilePath);
                    await sftp.end();

                    return res.json({ 
                        success: true, 
                        message: `تم تكوين الملف (${fileName}) ورفعه بنجاح عبر SFTP. يحتوي على ${sourceData.length} سجل.`
                    });
                } catch (sftpErr) {
                    sftp.end();
                    return res.status(500).json({ success: false, message: `فشل الرفع عبر SFTP: ${sftpErr.message}` });
                }
            } 
            
            else {
                return res.status(400).json({ success: false, message: `نوع الهدف غير مدعوم أو غير محدد: ${tgtType}` });
            }
        }

    } catch (err) {
        console.error("General Execution Error:", err);
        res.status(500).json({ success: false, message: err.message });
    } finally {
        if (connection) {
            await connection.close();
        }
    }
};
*/