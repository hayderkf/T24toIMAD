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
        // دالة مساعدة لتحويل التاريخ إلى نسق DD/MM/YYYY بذكاء
        const formatToDDMMYYYY = (dateVal) => {
            if (!dateVal) return '';
            // معالجة ذكية إذا كان التاريخ يأتي بصيغة DD-MM-YYYY مسبقاً (كما في الاندثار)
            if (typeof dateVal === 'string' && dateVal.match(/^\d{2}[-/]\d{2}[-/]\d{4}$/)) {
                return dateVal.replace(/-/g, '/'); // تحويل الشارطة إلى خط مائل
            }
            const d = new Date(dateVal);
            if (isNaN(d.getTime())) return dateVal;
            return `${String(d.getDate()).padStart(2, '0')}/${String(d.getMonth() + 1).padStart(2, '0')}/${d.getFullYear()}`;
        };

        // دالة مساعدة لتحويل التاريخ إلى نسق YYYYMMDD بلا فواصل (مطلوب لملف الشراء فقط)
        const formatToYYYYMMDD = (dateVal) => {
            if (!dateVal) return '';
            // إعادة ترتيب النصوص الجاهزة بلا فواصل
            if (typeof dateVal === 'string') {
                let m = dateVal.match(/^(\d{2})[-/](\d{2})[-/](\d{4})$/); // DD/MM/YYYY
                if (m) return `${m[3]}${m[2]}${m[1]}`;
                m = dateVal.match(/^(\d{4})[-/](\d{2})[-/](\d{2})$/); // YYYY/MM/DD
                if (m) return `${m[1]}${m[2]}${m[3]}`;
            }
            const d = new Date(dateVal);
            if (isNaN(d.getTime())) return dateVal;
            return `${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, '0')}${String(d.getDate()).padStart(2, '0')}`;
        };

        // بناء رقم الحساب الداخلي للشراء حسب اتفاق هجرة البيانات:
        // الفرع(3) + العملة(2 = 01 دينار ثابتة) + رقم الحساب الداخلي.
        // الحساب الكامل (16 خانة) يُترك كما هو دون تحويل.
        const buildInternalAccount = (acc, brchCode) => {
            const a = (acc == null ? '' : String(acc)).trim();
            if (a === '') return '';
            if (a.length >= 16) return a; // حساب كامل بالفعل → بلا تغيير
            const branch = String(brchCode == null ? '' : brchCode).padStart(3, '0');
            const CURRENCY = '01'; // الدينار (ثابت)
            return `${branch}${CURRENCY}${a}`;
        };

        // 1. تطبيق الهيكلية الصارمة الخاصة بعملية المشتريات (Fixed Assets Pure)
        if (opCode === 'FIXED_ASSETS_PURE' ) {
            sourceData = sourceData.map(row => {
                return {
                    // هذا الترتيب سيُجبر الـ CSV على الالتزام به
                    BRCH_CODE: row.BRCH_CODE || '',
                    CATG_CODE: row.CATG_CODE || '',
                    // استبدال FAEL_INVOICE بالاسم المطلوب في الـ BRD
                    CATG_B_DESC: row.CATG_B_DESC || row.FAEL_INVOICE || 'xxx', 
                    SCAT_CODE: row.SCAT_CODE || '',
                    ACNT_NUM_PUR: buildInternalAccount(row.ACNT_NUM_PUR, row.BRCH_CODE),
                    ACNT_NUM_SUP: buildInternalAccount(row.ACNT_NUM_SUP, row.BRCH_CODE),
                    FAEL_PURCHASE_DATE: formatToYYYYMMDD(row.FAEL_PURCHASE_DATE),
                    SUM_FAEL_PUR_AMOUNT_LC: row.SUM_FAEL_PUR_AMOUNT_LC || ''
                };
            });
        } 
        // 🟢 2. تطبيق الهيكلية الصارمة الخاصة بعملية الاندثار (Fixed Assets Depreciation)
        else if (opCode === 'FIXED_ASSETS_DUPR') {
            sourceData = sourceData.map(row => {
                return {
                    // الترتيب الصارم المطلوب في BRD الاندثار (7 أعمدة)
                    BRCH_CODE: row.BRCH_CODE || '',
                    CATG_CODE: row.CATG_CODE || '',
                    CATG_B_DESC: row.CATG_B_DESC || '',
                    ACNT_NUM_DPR: row.ACNT_NUM_DPR || '', // يُترك كما هو (بلا تحويل)
                    ACNT_NUM_FIX: buildInternalAccount(row.ACNT_NUM_FIX, row.BRCH_CODE), // يُحوّل فقط
                    FAEL_LAST_PROCESS_DATE: formatToDDMMYYYY(row.FAEL_LAST_PROCESS_DATE),
                    SUM_FAEL_DPR_MTH_AMT_LC: row.SUM_FAEL_DPR_MTH_AMT_LC || ''
                };
            });
        } 
        // 3. باقي العمليات العامة
        else {
            // تنسيق التواريخ فقط كإجراء وقائي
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
            // بحث ذكي عن عمود المبلغ
            const amountKey = Object.keys(firstRow).find(key => 
                key.toUpperCase().includes('AMOUNT') || 
                key.toUpperCase().includes('SALARY') || 
                key.toUpperCase().includes('AMT') || // 🟢 تمت إضافتها لتلتقط SUM_FAEL_DPR_MTH_AMT_LC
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