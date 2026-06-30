const { getDBConnection, oracledb } = require('../config/db'); // ✅ استيراد اتصالنا الموحد
const { hashPassword, verifyPassword, generateToken } = require('../utils/security');

// الأدوار المسموح بها (مطابقة لجدول APP_ROLES والواجهة) والحد الأدنى لكلمة المرور
const ALLOWED_ROLES = ['ADMIN', 'OPERATOR', 'VIEWER'];
const MIN_PASSWORD_LEN = 6;

// 1. تسجيل الدخول
exports.login = async (req, res) => {
    let { username, password } = req.body;
    username = (username || '').trim();

    if (!username || !password) {
        return res.status(400).json({ message: 'اسم المستخدم وكلمة المرور مطلوبان' });
    }

    let connection;
    try {
        connection = await getDBConnection();

        const userResult = await connection.execute(
            `SELECT USER_ID, USERNAME, FULL_NAME, PASSWORD_HASH, ROLE, IS_ACTIVE
             FROM APP_USERS
             WHERE USERNAME = :u`,
            [username]
        );

        // 🔐 رسالة موحّدة لمنع كشف وجود المستخدم من عدمه (User Enumeration)
        const GENERIC = 'اسم المستخدم أو كلمة المرور غير صحيحة';

        if (userResult.rows.length === 0) {
            return res.status(401).json({ message: GENERIC });
        }

        const user = userResult.rows[0];

        const passwordOk = user.PASSWORD_HASH
            ? await verifyPassword(password, user.PASSWORD_HASH)
            : false;
        if (!passwordOk) {
            return res.status(401).json({ message: GENERIC });
        }

        // 🔐 منع دخول الحسابات المعطّلة — نمنع فقط القيمة 0 الصريحة
        // (تنبيه: Number(null) === 0، لذا نستخدم المقارنة الصارمة كي لا نوقف القيم الفارغة القديمة)
        if (user.IS_ACTIVE === 0 || user.IS_ACTIVE === '0') {
            return res.status(403).json({ message: 'هذا الحساب غير مفعّل. يرجى مراجعة مدير النظام.' });
        }

        // جلب العمليات المسموحة
        const opsResult = await connection.execute(
            `SELECT o.OP_CODE FROM APP_OPERATIONS o
             JOIN APP_USER_OPS uo ON o.OP_ID = uo.OP_ID
             WHERE uo.USER_ID = :id`,
            [user.USER_ID]
        );
        const allowedOps = opsResult.rows.map(r => r.OP_CODE || r.op_code);

        const token = generateToken(user.USER_ID, user.USERNAME, user.ROLE, allowedOps);

        res.json({
            message: 'Login successful',
            token,
            id: user.USER_ID,
            username: user.USERNAME,
            fullName: user.FULL_NAME,
            role: user.ROLE,
            operations: allowedOps
        });

    } catch (err) {
        console.error("Login Error:", err);
        res.status(500).json({ message: 'خطأ في الخادم أثناء تسجيل الدخول' }); // 🔐 عدم تسريب تفاصيل الخطأ
    } finally {
        if (connection) await connection.close();
    }
};

// 2. إنشاء مستخدم جديد
exports.register = async (req, res) => {
    let { username, password, fullName, roleName } = req.body;
    username = (username || '').trim();
    roleName = (roleName || 'OPERATOR').toUpperCase();

    // 🔐 تحقّق من المدخلات
    if (!username || !password) {
        return res.status(400).json({ message: 'اسم المستخدم وكلمة المرور مطلوبان' });
    }
    if (password.length < MIN_PASSWORD_LEN) {
        return res.status(400).json({ message: `كلمة المرور يجب ألا تقل عن ${MIN_PASSWORD_LEN} أحرف` });
    }
    if (!ALLOWED_ROLES.includes(roleName)) {
        return res.status(400).json({ message: 'الدور غير صالح' });
    }

    let connection;
    try {
        const hashedPassword = await hashPassword(password);
        connection = await getDBConnection();

        // 🐛 إصلاح جوهري: كتابة ROLE و ROLE_ID معاً ليبقيا متطابقين (login يقرأ ROLE)
        const result = await connection.execute(
            `INSERT INTO APP_USERS (USERNAME, PASSWORD_HASH, FULL_NAME, ROLE, ROLE_ID, IS_ACTIVE)
             VALUES (:u, :p, :f, :r, (SELECT ROLE_ID FROM APP_ROLES WHERE ROLE_NAME = :r), 1)
             RETURNING USER_ID INTO :id`,
            {
                u: username,
                p: hashedPassword,
                f: fullName || null,
                r: roleName,
                id: { type: oracledb.NUMBER, dir: oracledb.BIND_OUT }
            }
        );
        res.status(201).json({ message: 'User created', userId: result.outBinds.id[0] });
    } catch (err) {
        // 🔐 اسم مستخدم مكرّر → رسالة واضحة بدل خطأ 500 خام
        if (err && (err.errorNum === 1 || /ORA-00001/.test(err.message || ''))) {
            return res.status(409).json({ message: 'اسم المستخدم موجود مسبقاً' });
        }
        console.error("Register Error:", err);
        res.status(500).json({ message: 'تعذّر إنشاء المستخدم' });
    } finally {
        if (connection) await connection.close();
    }
};

// 3. جلب جميع المستخدمين
// 3. جلب جميع المستخدمين
exports.getAllUsers = async (req, res) => {
    let connection;
    try {
        connection = await getDBConnection();
        // ✅ تم التعديل: جلب ROLE المباشر من جدول المستخدمين
        const result = await connection.execute(
            `SELECT USER_ID, USERNAME, FULL_NAME, ROLE 
             FROM APP_USERS 
             ORDER BY USER_ID DESC`
        );
        res.json(result.rows);
    } catch (err) { res.status(500).json({ error: err.message }); } 
    finally { if (connection) await connection.close(); }
};

// 4. حذف مستخدم
exports.deleteUser = async (req, res) => {
    const { id } = req.params;
    let connection;
    try {
        connection = await getDBConnection();
        
        if (id == 1) return res.status(400).json({ message: 'Cannot delete Super Admin!' });
        
        await connection.execute(`DELETE FROM APP_USERS WHERE USER_ID = :id`, [id]);
        res.json({ message: 'User deleted successfully' });
    } catch (err) {
        res.status(500).json({ error: err.message });
    } finally {
        if (connection) await connection.close();
    }
};

// 5. تعديل بيانات المستخدم
exports.updateUser = async (req, res) => {
    const { id } = req.params;
    const { fullName, roleName, password } = req.body;
    let connection;
    try {
        connection = await getDBConnection();
        let updates = [];
        let binds = { id: id };

        if (fullName) { updates.push("FULL_NAME = :f"); binds.f = fullName; }

        if (roleName) {
            const role = String(roleName).toUpperCase();
            if (!ALLOWED_ROLES.includes(role)) {
                return res.status(400).json({ message: 'الدور غير صالح' });
            }
            // 🐛 إصلاح جوهري: تحديث ROLE و ROLE_ID معاً (login يقرأ ROLE)
            updates.push("ROLE = :r");
            updates.push("ROLE_ID = (SELECT ROLE_ID FROM APP_ROLES WHERE ROLE_NAME = :r)");
            binds.r = role;
        }

        if (password) {
            if (String(password).length < MIN_PASSWORD_LEN) {
                return res.status(400).json({ message: `كلمة المرور يجب ألا تقل عن ${MIN_PASSWORD_LEN} أحرف` });
            }
            const newHash = await hashPassword(password);
            updates.push("PASSWORD_HASH = :p"); binds.p = newHash;
        }

        if (updates.length > 0) {
            const sql = `UPDATE APP_USERS SET ${updates.join(', ')} WHERE USER_ID = :id`;
            await connection.execute(sql, binds);
            res.json({ message: 'User updated successfully' });
        } else {
            res.json({ message: 'Nothing to update' });
        }
    } catch (err) {
        console.error("Update User Error:", err);
        res.status(500).json({ message: 'تعذّر تحديث المستخدم' });
    }
    finally { if (connection) await connection.close(); }
};

// 6. تحديث صلاحيات المستخدم
exports.updateUserOperations = async (req, res) => {
    const { id } = req.params;
    const { operations } = req.body; 
    let connection;
    try {
        connection = await getDBConnection();

        // نبدأ بحذف الصلاحيات القديمة (نستخدم autoCommit: false للتحكم اليدوي هنا)
        await connection.execute(`DELETE FROM APP_USER_OPS WHERE USER_ID = :id`, [id], { autoCommit: false });

        if (operations && operations.length > 0) {
            for (const opCode of operations) {
                await connection.execute(
                    `INSERT INTO APP_USER_OPS (USER_ID, OP_ID)
                     SELECT :userId, OP_ID FROM APP_OPERATIONS WHERE OP_CODE = :opCode`,
                    { userId: id, opCode: opCode },
                    { autoCommit: false }
                );
            }
        }
        
        await connection.commit(); // اعتماد التغييرات
        res.json({ message: 'Operations updated successfully' });
    } catch (err) {
        if (connection) await connection.rollback(); // التراجع عند الخطأ
        res.status(500).json({ error: err.message });
    } finally {
        if (connection) await connection.close();
    }
};

// 7. جلب قائمة العمليات المتاحة
exports.getAllOperations = async (req, res) => {
    let connection;
    try {
        connection = await getDBConnection();
        const result = await connection.execute(
            `SELECT OP_CODE, OP_NAME FROM APP_OPERATIONS`
        );
        res.json(result.rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
    finally { if (connection) await connection.close(); }
};
// 8. جلب العمليات المخصصة لمستخدم معين
exports.getUserOperations = async (req, res) => {
    const { id } = req.params;
    let connection;
    try {
        connection = await getDBConnection();
        const result = await connection.execute(
            `SELECT o.OP_CODE 
             FROM APP_OPERATIONS o 
             JOIN APP_USER_OPS uo ON o.OP_ID = uo.OP_ID 
             WHERE uo.USER_ID = :id`,
            [id]
        );
        
        // استخراج أكواد العمليات لتصبح مصفوفة جاهزة لـ Flutter
        const userOps = result.rows.map(r => r.OP_CODE || r.op_code); 
        
        res.json(userOps);
    } catch (err) { 
        res.status(500).json({ error: err.message }); 
    } finally { 
        if (connection) await connection.close(); 
    }
};