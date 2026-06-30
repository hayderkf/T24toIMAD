const { getDBConnection } = require('../config/db');

// 1. جلب العمليات (SELECT)
// 1. جلب العمليات (SELECT) - مفلترة برمجياً من الباكيند
exports.getAllOperations = async (req, res) => {
    let connection;
    try {
        connection = await getDBConnection();
        
        // بناء الاستعلام الأساسي (نفس الأعمدة التي كتبتها أنت)
        let sql = `SELECT 
            OP_ID, OP_CODE, OP_NAME, ICON_NAME, DESCRIPTION, IS_ACTIVE,
            
            SRC_TYPE,
            SRC_PROD_HOST, SRC_PROD_PORT, SRC_PROD_USER, SRC_PROD_PASS, SRC_PROD_PATH, 
            SRC_PROD_API_NAME, SRC_PROD_API_PARAMS, SRC_PROD_DB_NAME, SRC_PROD_DB_SCHEMA,
            SRC_PROD_ALLOWED_EXT, SRC_PROD_MAX_SIZE,

            SRC_TEST_HOST, SRC_TEST_PORT, SRC_TEST_USER, SRC_TEST_PASS, SRC_TEST_PATH, 
            SRC_TEST_API_NAME, SRC_TEST_API_PARAMS, SRC_TEST_DB_NAME, SRC_TEST_DB_SCHEMA,
            SRC_TEST_ALLOWED_EXT, SRC_TEST_MAX_SIZE,

            TGT_TYPE,
            TGT_PROD_HOST, TGT_PROD_PORT, TGT_PROD_USER, TGT_PROD_PASS, TGT_PROD_PATH, 
            TGT_PROD_API_NAME, TGT_PROD_API_PARAMS, TGT_PROD_DB_NAME, TGT_PROD_DB_SCHEMA,
            TGT_PROD_ALLOWED_EXT, TGT_PROD_MAX_SIZE,

            TGT_TEST_HOST, TGT_TEST_PORT, TGT_TEST_USER, TGT_TEST_PASS, TGT_TEST_PATH, 
            TGT_TEST_API_NAME, TGT_TEST_API_PARAMS, TGT_TEST_DB_NAME, TGT_TEST_DB_SCHEMA,
            TGT_TEST_ALLOWED_EXT, TGT_TEST_MAX_SIZE
            FROM APP_OPERATIONS`;

        let binds = {};

        // 🟢 الفلترة السحرية: إذا لم يكن أدمن، اربط بجدول APP_USER_OPS 
        if (req.user.role !== 'ADMIN') {
            sql += ` WHERE OP_ID IN (SELECT OP_ID FROM APP_USER_OPS WHERE USER_ID = :userId) AND IS_ACTIVE = 1`;
            binds.userId = req.user.id; // أخذنا رقم المستخدم من التوكن مباشرة
        }

        sql += ` ORDER BY OP_ID ASC`;

        const result = await connection.execute(sql, binds);
        res.json(result.rows);
        
    } catch (err) { 
        console.error("Error fetching operations:", err);
        res.status(500).json({ error: err.message }); 
    } finally { 
        if (connection) await connection.close(); 
    }
};

// 2. إنشاء عملية جديدة (INSERT)
exports.createOperation = async (req, res) => {
    const { 
        code, name, icon, desc, isActive,
        
        // Source
        srcType,
        srcProdHost, srcProdPort, srcProdUser, srcProdPass, srcProdPath, srcProdApiName, srcProdApiParams, srcProdDbName, srcProdDbSchema, srcProdAllowedExt, srcProdMaxSize,
        srcTestHost, srcTestPort, srcTestUser, srcTestPass, srcTestPath, srcTestApiName, srcTestApiParams, srcTestDbName, srcTestDbSchema, srcTestAllowedExt, srcTestMaxSize,

        // Target
        tgtType,
        tgtProdHost, tgtProdPort, tgtProdUser, tgtProdPass, tgtProdPath, tgtProdApiName, tgtProdApiParams, tgtProdDbName, tgtProdDbSchema, tgtProdAllowedExt, tgtProdMaxSize,
        tgtTestHost, tgtTestPort, tgtTestUser, tgtTestPass, tgtTestPath, tgtTestApiName, tgtTestApiParams, tgtTestDbName, tgtTestDbSchema, tgtTestAllowedExt, tgtTestMaxSize
    } = req.body;

    let connection;
    try {
        connection = await getDBConnection();
        
        const sql = `INSERT INTO APP_OPERATIONS (
            OP_CODE, OP_NAME, ICON_NAME, DESCRIPTION, IS_ACTIVE,
            
            SRC_TYPE,
            SRC_PROD_HOST, SRC_PROD_PORT, SRC_PROD_USER, SRC_PROD_PASS, SRC_PROD_PATH, SRC_PROD_API_NAME, SRC_PROD_API_PARAMS, SRC_PROD_DB_NAME, SRC_PROD_DB_SCHEMA, SRC_PROD_ALLOWED_EXT, SRC_PROD_MAX_SIZE,
            SRC_TEST_HOST, SRC_TEST_PORT, SRC_TEST_USER, SRC_TEST_PASS, SRC_TEST_PATH, SRC_TEST_API_NAME, SRC_TEST_API_PARAMS, SRC_TEST_DB_NAME, SRC_TEST_DB_SCHEMA, SRC_TEST_ALLOWED_EXT, SRC_TEST_MAX_SIZE,
            
            TGT_TYPE,
            TGT_PROD_HOST, TGT_PROD_PORT, TGT_PROD_USER, TGT_PROD_PASS, TGT_PROD_PATH, TGT_PROD_API_NAME, TGT_PROD_API_PARAMS, TGT_PROD_DB_NAME, TGT_PROD_DB_SCHEMA, TGT_PROD_ALLOWED_EXT, TGT_PROD_MAX_SIZE,
            TGT_TEST_HOST, TGT_TEST_PORT, TGT_TEST_USER, TGT_TEST_PASS, TGT_TEST_PATH, TGT_TEST_API_NAME, TGT_TEST_API_PARAMS, TGT_TEST_DB_NAME, TGT_TEST_DB_SCHEMA, TGT_TEST_ALLOWED_EXT, TGT_TEST_MAX_SIZE
        ) VALUES (
            :code, :name, :icon, :description, :active, 
            
            :srcType,
            :srcProdHost, :srcProdPort, :srcProdUser, :srcProdPass, :srcProdPath, :srcProdApiName, :srcProdApiParams, :srcProdDbName, :srcProdDbSchema, :srcProdAllowedExt, :srcProdMaxSize,
            :srcTestHost, :srcTestPort, :srcTestUser, :srcTestPass, :srcTestPath, :srcTestApiName, :srcTestApiParams, :srcTestDbName, :srcTestDbSchema, :srcTestAllowedExt, :srcTestMaxSize,
            
            :tgtType,
            :tgtProdHost, :tgtProdPort, :tgtProdUser, :tgtProdPass, :tgtProdPath, :tgtProdApiName, :tgtProdApiParams, :tgtProdDbName, :tgtProdDbSchema, :tgtProdAllowedExt, :tgtProdMaxSize,
            :tgtTestHost, :tgtTestPort, :tgtTestUser, :tgtTestPass, :tgtTestPath, :tgtTestApiName, :tgtTestApiParams, :tgtTestDbName, :tgtTestDbSchema, :tgtTestAllowedExt, :tgtTestMaxSize
        )`;

        const binds = { 
            code: code.toUpperCase(), 
            name, icon, 
            description: desc, // ✅ Fix ORA-01745
            active: isActive ? 1 : 0,
            
            srcType,
            srcProdHost, srcProdPort, srcProdUser, srcProdPass, srcProdPath, srcProdApiName, srcProdApiParams, srcProdDbName, srcProdDbSchema, srcProdAllowedExt, srcProdMaxSize,
            srcTestHost, srcTestPort, srcTestUser, srcTestPass, srcTestPath, srcTestApiName, srcTestApiParams, srcTestDbName, srcTestDbSchema, srcTestAllowedExt, srcTestMaxSize,
            
            tgtType,
            tgtProdHost, tgtProdPort, tgtProdUser, tgtProdPass, tgtProdPath, tgtProdApiName, tgtProdApiParams, tgtProdDbName, tgtProdDbSchema, tgtProdAllowedExt, tgtProdMaxSize,
            tgtTestHost, tgtTestPort, tgtTestUser, tgtTestPass, tgtTestPath, tgtTestApiName, tgtTestApiParams, tgtTestDbName, tgtTestDbSchema, tgtTestAllowedExt, tgtTestMaxSize
        };

        await connection.execute(sql, binds);
        res.status(201).json({ message: 'Operation saved successfully' });
        
    } catch (err) { 
        console.error("Error creating operation:", err);
        res.status(500).json({ error: err.message }); 
    } finally { 
        if (connection) await connection.close(); 
    }
};

// 3. تحديث عملية (UPDATE)
exports.updateOperation = async (req, res) => {
    const { id } = req.params;
    const { 
        name, icon, desc, isActive,
        srcType,
        srcProdHost, srcProdPort, srcProdUser, srcProdPass, srcProdPath, srcProdApiName, srcProdApiParams, srcProdDbName, srcProdDbSchema, srcProdAllowedExt, srcProdMaxSize,
        srcTestHost, srcTestPort, srcTestUser, srcTestPass, srcTestPath, srcTestApiName, srcTestApiParams, srcTestDbName, srcTestDbSchema, srcTestAllowedExt, srcTestMaxSize,
        tgtType,
        tgtProdHost, tgtProdPort, tgtProdUser, tgtProdPass, tgtProdPath, tgtProdApiName, tgtProdApiParams, tgtProdDbName, tgtProdDbSchema, tgtProdAllowedExt, tgtProdMaxSize,
        tgtTestHost, tgtTestPort, tgtTestUser, tgtTestPass, tgtTestPath, tgtTestApiName, tgtTestApiParams, tgtTestDbName, tgtTestDbSchema, tgtTestAllowedExt, tgtTestMaxSize
    } = req.body;

    let connection;
    try {
        connection = await getDBConnection();
        
        const sql = `UPDATE APP_OPERATIONS SET 
            OP_NAME = :name, ICON_NAME = :icon, DESCRIPTION = :description, IS_ACTIVE = :active,
            
            SRC_TYPE = :srcType,
            SRC_PROD_HOST = :srcProdHost, SRC_PROD_PORT = :srcProdPort, SRC_PROD_USER = :srcProdUser, SRC_PROD_PASS = :srcProdPass, 
            SRC_PROD_PATH = :srcProdPath, SRC_PROD_API_NAME = :srcProdApiName, SRC_PROD_API_PARAMS = :srcProdApiParams,
            SRC_PROD_DB_NAME = :srcProdDbName, SRC_PROD_DB_SCHEMA = :srcProdDbSchema,
            SRC_PROD_ALLOWED_EXT = :srcProdAllowedExt, SRC_PROD_MAX_SIZE = :srcProdMaxSize,

            SRC_TEST_HOST = :srcTestHost, SRC_TEST_PORT = :srcTestPort, SRC_TEST_USER = :srcTestUser, SRC_TEST_PASS = :srcTestPass, 
            SRC_TEST_PATH = :srcTestPath, SRC_TEST_API_NAME = :srcTestApiName, SRC_TEST_API_PARAMS = :srcTestApiParams,
            SRC_TEST_DB_NAME = :srcTestDbName, SRC_TEST_DB_SCHEMA = :srcTestDbSchema,
            SRC_TEST_ALLOWED_EXT = :srcTestAllowedExt, SRC_TEST_MAX_SIZE = :srcTestMaxSize,

            TGT_TYPE = :tgtType,
            TGT_PROD_HOST = :tgtProdHost, TGT_PROD_PORT = :tgtProdPort, TGT_PROD_USER = :tgtProdUser, TGT_PROD_PASS = :tgtProdPass, 
            TGT_PROD_PATH = :tgtProdPath, TGT_PROD_API_NAME = :tgtProdApiName, TGT_PROD_API_PARAMS = :tgtProdApiParams,
            TGT_PROD_DB_NAME = :tgtProdDbName, TGT_PROD_DB_SCHEMA = :tgtProdDbSchema,
            TGT_PROD_ALLOWED_EXT = :tgtProdAllowedExt, TGT_PROD_MAX_SIZE = :tgtProdMaxSize,

            TGT_TEST_HOST = :tgtTestHost, TGT_TEST_PORT = :tgtTestPort, TGT_TEST_USER = :tgtTestUser, TGT_TEST_PASS = :tgtTestPass, 
            TGT_TEST_PATH = :tgtTestPath, TGT_TEST_API_NAME = :tgtTestApiName, TGT_TEST_API_PARAMS = :tgtTestApiParams,
            TGT_TEST_DB_NAME = :tgtTestDbName, TGT_TEST_DB_SCHEMA = :tgtTestDbSchema,
            TGT_TEST_ALLOWED_EXT = :tgtTestAllowedExt, TGT_TEST_MAX_SIZE = :tgtTestMaxSize

            WHERE OP_ID = :id`;

        const binds = { 
            name, icon, 
            description: desc, // ✅ Fix ORA-01745
            active: isActive ? 1 : 0,
            
            srcType,
            srcProdHost, srcProdPort, srcProdUser, srcProdPass, srcProdPath, srcProdApiName, srcProdApiParams, srcProdDbName, srcProdDbSchema, srcProdAllowedExt, srcProdMaxSize,
            srcTestHost, srcTestPort, srcTestUser, srcTestPass, srcTestPath, srcTestApiName, srcTestApiParams, srcTestDbName, srcTestDbSchema, srcTestAllowedExt, srcTestMaxSize,
            
            tgtType,
            tgtProdHost, tgtProdPort, tgtProdUser, tgtProdPass, tgtProdPath, tgtProdApiName, tgtProdApiParams, tgtProdDbName, tgtProdDbSchema, tgtProdAllowedExt, tgtProdMaxSize,
            tgtTestHost, tgtTestPort, tgtTestUser, tgtTestPass, tgtTestPath, tgtTestApiName, tgtTestApiParams, tgtTestDbName, tgtTestDbSchema, tgtTestAllowedExt, tgtTestMaxSize,
            
            id 
        };

        await connection.execute(sql, binds);
        res.json({ message: 'Operation updated successfully' });
    } catch (err) { 
        console.error("Error updating operation:", err);
        res.status(500).json({ error: err.message }); 
    } finally { 
        if (connection) await connection.close(); 
    }
};

// 4. حذف عملية (DELETE)
exports.deleteOperation = async (req, res) => {
    const { id } = req.params;
    let connection;
    try {
        connection = await getDBConnection();
        // حذف الارتباطات أولاً
        await connection.execute(`DELETE FROM APP_USER_OPS WHERE OP_ID = :id`, [id]);
        // حذف العملية
        await connection.execute(`DELETE FROM APP_OPERATIONS WHERE OP_ID = :id`, [id]);
        res.json({ message: 'Operation deleted successfully' });
    } catch (err) { 
        console.error("Error deleting operation:", err);
        res.status(500).json({ error: err.message }); 
    } finally { 
        if (connection) await connection.close(); 
    }
};