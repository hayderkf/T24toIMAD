const fs = require('fs');
const axios = require('axios'); // ✅ لإرسال الطلب الخارجي
const { getDBConnection } = require('../../config/db');

// --- إعدادات ثابتة (غيرها لاحقاً) ---
const FIXED_GL_ACCOUNT = "IQD1204100230001"; // رقم حساب GL المدين (الصندوق، موحّد مع الحافز)
const T24_API_URL = "http://YOUR_T24_SERVER_IP:PORT/api/transaction"; // ⚠️ ضع رابط الـ API هنا
const ORDERING_BANK = "B.O.D"; // اسم البنك الطالب

exports.executePaidLeave = async (req, res) => {
    // 1. التحقق من الملف
    if (!req.file) {
        return res.status(400).json({ success: false, message: 'لم يتم رفع أي ملف!' });
    }

    const opCode = req.params.opCode || req.body.opCode || "PAID_LEAVE";
    const { isTestEnv } = req.body;
    const action = req.body.action || 'EXECUTE'; // 🆕 PREVIEW (بناء بلا إرسال) أو EXECUTE

    console.log(`🔍 التشخيص: الـ opCode المستلم هو: [${opCode}]`);
    const filePath = req.file.path;

    // مصفوفات التقرير
    const validTransactions = []; // القيود الجاهزة للإرسال
    const matchedAccounts = [];   // للعرض في الفرونت إند
    const unmatchedAccounts = []; // الحسابات غير الموجودة في الجدول
    const parsingErrors = [];     // أخطاء في تنسيق الملف

    let connection;

    try {
        console.log(`\n🔴 ================= بدء التشخيص (DEBUG START) =================`);
        console.log(`🚀 بدء معالجة الإجازات...`);
        
        // 2. قراءة الملف
        const fileContent = fs.readFileSync(filePath, 'utf-8');
        const lines = fileContent.split(/\r?\n/);
        console.log(`📂 تم قراءة الملف بنجاح. عدد الأسطر: ${lines.length}`);

        // 3. فتح الاتصال بقاعدة البيانات
        connection = await getDBConnection();
        console.log(`🔌 تم الاتصال بقاعدة البيانات.`);
// 🔍 استعلام لجلب إعدادات الـ API الخاصة بهذه العملية من جدولك
        // const opSettings = await connection.execute(
        //     `SELECT SRC_PROD_HOST, SRC_PROD_PORT, SRC_PROD_API_NAME, 
        //             SRC_TEST_HOST, SRC_TEST_PORT, SRC_TEST_API_NAME 
        //      FROM APP_OPERATIONS WHERE OP_CODE = :code`,
        //     [opCode]
        // );
        const opSettings = await connection.execute(
            `SELECT TGT_PROD_PATH, TGT_TEST_PATH 
             FROM APP_OPERATIONS WHERE OP_CODE = :code`,
            [opCode]
        );

       if (!opSettings.rows || opSettings.rows.length === 0) {
            throw new Error(`إعدادات العملية (${opCode}) غير موجودة في جدول APP_OPERATIONS`);
        }

        const row = opSettings.rows[0];
        // معالجة البيانات سواء كانت Object أو Array
        const settings = Array.isArray(row) ? {
            TGT_PROD_PATH: row[0],
            TGT_TEST_PATH: row[1]
        } : row;
        
      // اختيار الرابط بناءً على قيمة isTestEnv القادمة من Flutter
        let t24Url;
        const isTest = String(isTestEnv) === 'true';

        if (isTest) {
            t24Url = settings.TGT_TEST_PATH || settings.tgt_test_path;
        } else {
            t24Url = settings.TGT_PROD_PATH || settings.tgt_prod_path;
        }

       if (!t24Url) {
            throw new Error(`الرابط المطلوب غير متوفر في قاعدة البيانات لهذه البيئة`);
        }

        console.log(`📡 البيئة: ${isTest ? 'TEST' : 'PROD'}`);
        console.log(`📡 الرابط المستخدم من القاعدة: ${t24Url}`);
        // 4. الدوران على كل سطر في الملف
        for (let index = 0; index < lines.length; index++) {
            const line = lines[index].trim();
            if (line.length === 0) continue;

            // طباعة فاصل وتفاصيل السطر الحالي
            console.log(`\n🔹 معالجة السطر رقم [${index + 1}]:`);
            console.log(`   📝 المحتوى الخام: "${line}"`);

            // التحقق من الطول (18 خانة)
            if (line.length !== 18) {
                console.log(`   ❌ خطأ: طول السطر غير صحيح (${line.length} حرف)`);
                parsingErrors.push(`سطر ${index + 1}: الطول غير صحيح (${line})`);
                continue;
            }

            try {
                // أ. استخراج الـ 6 أرقام من الملف
                const shortAccStr = line.substring(0, 6); 
                
                // ب. معالجة المبلغ
                const amountStr = line.substring(6, 18);
                const integerPart = amountStr.substring(0, 9);
                const decimalPart = amountStr.substring(9, 12);
                const finalAmount = parseFloat(`${parseInt(integerPart, 10)}.${decimalPart}`);

                // --- 🔍 منطق المطابقة ---
                
                // نضيف صفر في البداية لتصبح 7 خانات وتطابق قاعدة البيانات
                const lookupKey = '0' + shortAccStr; 

                // طباعة قيم البحث للتأكد
                console.log(`   🔍 الرقم في الملف (6 خانات): "${shortAccStr}"`);
                console.log(`   🔑 مفتاح البحث المولد (7 خانات): "${lookupKey}"`);
                console.log(`   💰 المبلغ المستخرج: ${finalAmount}`);

                // تنفيذ الاستعلام
                const result = await connection.execute(
                    `SELECT CACC_NUM, CACC_B_NAME FROM H_ACC_SUB WHERE ACC = :acc`,
                    [lookupKey]
                );

                if (result.rows.length > 0) {
                  const row = result.rows[0];
                    
                    // --- 🐛 تصحيح القراءة (الجديد) ---
                    let fullAccountNumber, employeeName;

                    if (Array.isArray(row)) {
                        // إذا كانت مصفوفة (Array)
                        fullAccountNumber = row[0];
                        employeeName = row[1];
                    } else {
                        // إذا كانت كائن (Object) - المفاتيح غالباً تكون Uppercase في أوراكل
                        // نطبع السطر لنرى شكله في التيرمينال
                        if (index === 0) console.log("   🐛 شكل البيانات القادمة من DB:", row);
                        
                        fullAccountNumber = row.CACC_NUM || row.cacc_num; 
                        employeeName = row.CACC_B_NAME || row.cacc_b_name;
                    }

                    // التحقق النهائي
                    if (!fullAccountNumber) {
                        console.error(`⚠️ تحذير سطر ${index+1}: الحساب موجود لكن القيمة فارغة!`);
                        fullAccountNumber = "MISSING_VALUE"; 
                    }

                    console.log(`   ✅ نجاح سطر ${index+1}: ${employeeName} (${fullAccountNumber})`);
                    // بناء كائن الحركة
                    const transactionItem = {
                        creditAccountId: fullAccountNumber,
                        debitAccountId: FIXED_GL_ACCOUNT,
                        creditAmount: finalAmount,
                        creditCurrencyId: "IQD",
                        debitCurrencyId: "IQD",
                        profitCentreDept: 1,
                        transactionId: `TR${Date.now()}${index}`, 
                        transactionType: "ACPL",
                        orderingBank: ORDERING_BANK
                    };

                    validTransactions.push(transactionItem);
                    
                    matchedAccounts.push({
                        line: index + 1,
                        shortAcc: shortAccStr,
                        fullAcc: fullAccountNumber,
                        name: employeeName,
                        amount: finalAmount
                    });

                } else {
                    // ❌ لم يتم العثور على الحساب
                    console.log(`   ❌ فشل: لم يتم العثور على الحساب في DB.`);
                    console.log(`      -> بحثنا عن: "${lookupKey}" ولم نجده.`);

                    unmatchedAccounts.push({
                        line: index + 1,
                        shortAcc: shortAccStr,
                        amount: finalAmount,
                        reason: "غير موجود في جدول H_ACC_SUB"
                    });
                }

            } catch (err) {
                console.error(`   💥 خطأ فني أثناء المعالجة: ${err.message}`);
                parsingErrors.push(`سطر ${index + 1}: خطأ فني - ${err.message}`);
            }
        } // نهاية اللوب

        // حذف الملف المؤقت
        fs.unlinkSync(filePath);

        console.log(`\n🔴 ================= نهاية التشخيص (DEBUG END) =================`);
        console.log(`📊 الملخص:`);
        console.log(`   ✅ عدد التطابقات: ${matchedAccounts.length}`);
        console.log(`   ❌ عدد غير المطابق: ${unmatchedAccounts.length}`);

        // 5. بناء الطلب النهائي (The Body)
        const apiPayload = {
            header: {},
            body: validTransactions
        };

        // 🆕 وضع المعاينة (PREVIEW): نعيد الـ payload المتكوّن دون أي إرسال إلى T24
        if (action === 'PREVIEW') {
            return res.json({
                success: true,
                isPreview: true,
                message: `معاينة فقط (لم يُرسل). القيود الجاهزة: ${matchedAccounts.length} | غير موجود: ${unmatchedAccounts.length}`,
                data: matchedAccounts,
                report: {
                    totalLines: lines.length,
                    matchedCount: matchedAccounts.length,
                    unmatchedCount: unmatchedAccounts.length,
                    unmatchedDetails: unmatchedAccounts,
                    parsingErrors: parsingErrors,
                    apiPayload: apiPayload,
                    apiStatus: "PREVIEW",
                    apiResponse: null
                }
            });
        }

        // 6. إرسال الطلب إلى T24
        let apiResponse = null;
        let apiStatus = "NOT_SENT";

     if (validTransactions.length > 0) {
            try {
                console.log(`📡 جاري الاتصال الحقيقي بـ T24 وإرسال ${validTransactions.length} قيد...`);
                
                // ✅ 1. تنفيذ الطلب الحقيقي (إلغاء التعليق)
                // const response = await axios.post(T24_API_URL, apiPayload, {
                //     timeout: 30000 // مهلة 30 ثانية
                // });
                const response = await axios.post(t24Url, apiPayload, { timeout: 30000 });

                // ✅ 2. تخزين الرد الحقيقي القادم من T24
                apiResponse = response.data;
                apiStatus = "SENT_SUCCESS";
                
                console.log("✅ تم استلام الرد من السيرفر بنجاح.");

            } catch (apiErr) {
                console.error("❌ فشل الاتصال بـ T24:", apiErr.message);
                apiStatus = "FAILED";
                
                // ✅ 3. في حالة الخطأ، نخزن تفاصيل الخطأ القادمة من السيرفر (إن وجدت)
                if (apiErr.response) {
                    // السيرفر رد ولكن برمز خطأ (مثلاً 400 أو 500)
                    apiResponse = apiErr.response.data;
                } else {
                    // خطأ في الشبكة أو الاتصال
                    apiResponse = { error: apiErr.message, details: "Network Error or Timeout" };
                }
            }
        } else {
            console.log(`⚠️ لا توجد قيود صالحة للإرسال.`);
        }

        // 7. الرد النهائي
        res.json({
            success: true,
            message: `تمت المعالجة. المطابقة: ${matchedAccounts.length} | غير موجود: ${unmatchedAccounts.length}`,
            data: matchedAccounts,
            report: {
                totalLines: lines.length,
                matchedCount: matchedAccounts.length,
                unmatchedCount: unmatchedAccounts.length,
                unmatchedDetails: unmatchedAccounts,
                parsingErrors: parsingErrors,
                apiPayload: apiPayload,
                apiStatus: apiStatus,
                apiResponse: apiResponse
            }
        });

    } catch (err) {
        console.error("❌ Fatal Error:", err);
        if (fs.existsSync(filePath)) fs.unlinkSync(filePath);
        res.status(500).json({ success: false, message: `فشل النظام: ${err.message}` });
    } finally {
        if (connection) {
            try { await connection.close(); } catch (e) { console.error(e); }
        }
    }
};