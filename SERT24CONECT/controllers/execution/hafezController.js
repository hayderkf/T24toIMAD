// ============================================================================
//  Hafez 90% Controller  (الحافز ٩٠٪)
//  ------------------------------------------------------------------------
//  يعمل على نمط الإجازات المدفوعة (paidLeaveController) مع فرق جوهري:
//   - المصدر: قراءة مباشرة من جدول قاعدة البيانات HAF_NET_TEN_AMT_T24
//     (وليس رفع ملف).
//   - المبلغ المُرسل: HAFEZ_AMOUNT فقط (نتجاهل عمود الـ 10% TEN_AMOUNT).
//   - رقم الحساب: EMPL_ACCOUNT_NBR يُستخدم كما هو (بلا بحث في H_ACC_SUB).
//   - نوع الحركة في T24: ACHZ.
//   - رابط T24: يُقرأ من صف العملية في APP_OPERATIONS (TGT_TEST_PATH / TGT_PROD_PATH).
// ============================================================================

const axios = require('axios');
const { getDBConnection } = require('../../config/db');

// --- إعدادات ثابتة (⚠️ عدّلها بالقيم الحقيقية قبل التشغيل الفعلي) ---
const HAFEZ_GL_ACCOUNT = "IQD1204100230001"; // حساب GL المدين (الصندوق) للحافز
const ORDERING_BANK   = "B.O.D";   // اسم البنك الطالب
const TRANSACTION_TYPE = "ACHZ";   // نوع حركة الحافز 90% (من ملف IMAD-Scc)
const SOURCE_TABLE_FALLBACK = "HAF_NET_TEN_AMT_T24"; // يُستخدم إن لم يُحدَّد في إعدادات العملية

exports.executeHafez = async (req, res) => {
    const opCode = req.params.opCode || req.body.opCode || "HAFEZ";
    const { isTestEnv } = req.body;
    const action = req.body.action || 'EXECUTE'; // PREVIEW (معاينة) أو EXECUTE (تنفيذ فعلي)
    const isTest = String(isTestEnv) === 'true';

    // 🆕 مرونة وقت التنفيذ: نوع الحركة والرابط قادمان من الواجهة (يتجاوزان الثابت/المخزَّن إن وُجدا)
    const txType = (req.body.transactionType || '').trim() || TRANSACTION_TYPE;
    const overrideUrl = (req.body.targetUrl || '').trim();

    let connection;

    // مصفوفات التقرير
    const validTransactions = []; // القيود الجاهزة للإرسال
    const matchedAccounts = [];   // للعرض في الفرونت إند
    const invalidAccounts = [];   // صفوف بها حساب فارغ أو مبلغ غير صالح

    try {
        console.log(`\n🟢 ===== بدء معالجة الحافز (HAFEZ) | البيئة: ${isTest ? 'TEST' : 'PROD'} | الإجراء: ${action} =====`);

        connection = await getDBConnection();

        // ==========================================================
        // 1. جلب إعدادات العملية من جدول APP_OPERATIONS
        // ==========================================================
        const opSettings = await connection.execute(
            `SELECT SRC_TEST_PATH, SRC_PROD_PATH,
                    TGT_TEST_PATH, TGT_PROD_PATH,
                    TGT_TEST_USER, TGT_TEST_PASS,
                    TGT_PROD_USER, TGT_PROD_PASS
             FROM APP_OPERATIONS WHERE OP_CODE = :code`,
            [opCode]
        );

        if (!opSettings.rows || opSettings.rows.length === 0) {
            throw new Error(`إعدادات العملية (${opCode}) غير موجودة في جدول APP_OPERATIONS`);
        }
        const settings = opSettings.rows[0];

        // اسم جدول المصدر حسب البيئة (مع قيمة احتياطية)
        const sourceTable = (isTest ? settings.SRC_TEST_PATH : settings.SRC_PROD_PATH) || SOURCE_TABLE_FALLBACK;

        // رابط T24 وبيانات الاعتماد حسب البيئة
        const t24Url  = overrideUrl || (isTest ? settings.TGT_TEST_PATH : settings.TGT_PROD_PATH);
        const t24User = isTest ? settings.TGT_TEST_USER : settings.TGT_PROD_USER;
        const t24Pass = isTest ? settings.TGT_TEST_PASS : settings.TGT_PROD_PASS;

        console.log(`📂 جدول المصدر: ${sourceTable}`);

        // ==========================================================
        // 2. قراءة البيانات من جدول الحافز
        // ==========================================================
        let sourceData = [];
        try {
            const dataResult = await connection.execute(`SELECT * FROM ${sourceTable}`);
            sourceData = dataResult.rows || [];
        } catch (dbErr) {
            throw new Error(`خطأ في قراءة جدول المصدر (${sourceTable}): ${dbErr.message}`);
        }

        if (sourceData.length === 0) {
            return res.json({ success: false, message: `لا توجد بيانات في جدول المصدر (${sourceTable}).` });
        }

        // ==========================================================
        // 3. بناء القيود (حساب الموظف + مبلغ الحافز فقط)
        // ==========================================================
        for (let index = 0; index < sourceData.length; index++) {
            const row = sourceData[index];

            // أسماء أعمدة دفاعية (لتغطّي اختلاف التسمية المحتمل)
            const account = row.EMPL_ACCOUNT_NBR || row.EMPL_ACC_NBR || row.EMPL_ACCNT_NBR || row.ACCOUNT_NBR;
            const rawAmount = row.HAFEZ_AMOUNT != null ? row.HAFEZ_AMOUNT : row.HAFEZ_AMT;
            const amount = Number(rawAmount);

            // تحقق من صلاحية الصف
            if (!account || String(account).trim() === '' || !isFinite(amount) || amount <= 0) {
                invalidAccounts.push({
                    line: index + 1,
                    account: account || '(فارغ)',
                    amount: isFinite(amount) ? amount : 0,
                    reason: !account ? 'حساب فارغ' : 'مبلغ غير صالح'
                });
                continue;
            }

            const fullAccount = String(account).trim();

            const transactionItem = {
                creditAccountId: fullAccount,
                debitAccountId: HAFEZ_GL_ACCOUNT,
                creditAmount: amount,
                creditCurrencyId: "IQD",
                debitCurrencyId: "IQD",
                profitCentreDept: 1,
                transactionId: `TR${Date.now()}${index}`,
                transactionType: txType,
                orderingBank: ORDERING_BANK
            };

            validTransactions.push(transactionItem);
            matchedAccounts.push({
                line: index + 1,
                fullAcc: fullAccount,
                amount: amount
            });
        }

        const totalAmount = matchedAccounts.reduce((sum, r) => sum + r.amount, 0);
        console.log(`📊 صالح: ${matchedAccounts.length} | غير صالح: ${invalidAccounts.length} | الإجمالي: ${totalAmount}`);

        // ==========================================================
        // 4. مرحلة المعاينة (PREVIEW) — عرض دون إرسال
        // ==========================================================
        if (action === 'PREVIEW') {
            return res.json({
                success: true,
                isPreview: true,
                message: `تم جلب ${matchedAccounts.length} سجل من ${sourceTable}.`,
                summary: {
                    totalRecords: sourceData.length,
                    validCount: matchedAccounts.length,
                    invalidCount: invalidAccounts.length,
                    totalAmount: totalAmount
                },
                data: matchedAccounts,
                report: {
                    totalLines: sourceData.length,
                    matchedCount: matchedAccounts.length,
                    unmatchedCount: invalidAccounts.length,
                    unmatchedDetails: invalidAccounts,
                    apiPayload: { header: {}, body: validTransactions }
                }
            });
        }

        // ==========================================================
        // 5. التنفيذ الفعلي (EXECUTE) — الإرسال إلى T24
        // ==========================================================
        const apiPayload = { header: {}, body: validTransactions };

        if (!t24Url) {
            throw new Error(`رابط T24 (TGT_${isTest ? 'TEST' : 'PROD'}_PATH) غير محدد في إعدادات العملية.`);
        }

        let apiResponse = null;
        let apiStatus = "NOT_SENT";

        if (validTransactions.length > 0) {
            try {
                console.log(`📡 إرسال ${validTransactions.length} قيد حافز إلى T24: ${t24Url}`);
                const response = await axios.post(t24Url, apiPayload, {
                    timeout: 30000,
                    auth: t24User ? { username: t24User, password: t24Pass } : undefined
                });
                apiResponse = response.data;
                apiStatus = "SENT_SUCCESS";
                console.log("✅ تم استلام رد T24 بنجاح.");
            } catch (apiErr) {
                console.error("❌ فشل الاتصال بـ T24:", apiErr.message);
                apiStatus = "FAILED";
                apiResponse = apiErr.response
                    ? apiErr.response.data
                    : { error: apiErr.message, details: "Network Error or Timeout" };
            }
        } else {
            console.log("⚠️ لا توجد قيود صالحة للإرسال.");
        }

        return res.json({
            success: true,
            message: `تمت المعالجة. صالح: ${matchedAccounts.length} | غير صالح: ${invalidAccounts.length}`,
            data: matchedAccounts,
            report: {
                totalLines: sourceData.length,
                matchedCount: matchedAccounts.length,
                unmatchedCount: invalidAccounts.length,
                unmatchedDetails: invalidAccounts,
                apiPayload: apiPayload,
                apiStatus: apiStatus,
                apiResponse: apiResponse
            }
        });

    } catch (err) {
        console.error("❌ Hafez Fatal Error:", err);
        res.status(500).json({ success: false, message: `فشل النظام: ${err.message}` });
    } finally {
        if (connection) {
            try { await connection.close(); } catch (e) { console.error(e); }
        }
    }
};
