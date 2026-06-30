class OperationModel {
  final int? id;
  final String code;
  final String name;
  final String? iconName;
  final String? description;
  final bool isActive;

  // =========================================================
  // 📤 SOURCE CONFIGURATION
  // =========================================================
  final String srcType; // DB, SFTP, API, FILE, NON

  // --- Source: Production Environment ---
  final String? srcProdHost;
  final int? srcProdPort;
  final String? srcProdUser;
  final String? srcProdPass;
  final String? srcProdPath;       // Path / Table / URL
  final String? srcProdApiName;
  final String? srcProdApiParams;
  final String? srcProdDbName;     // ✅ DB Specific
  final String? srcProdDbSchema;   // ✅ DB Specific
  final String? srcProdAllowedExt; // ✅ File Upload Specific
  final int? srcProdMaxSize;       // ✅ File Upload Specific

  // --- Source: Test Environment ---
  final String? srcTestHost;
  final int? srcTestPort;
  final String? srcTestUser;
  final String? srcTestPass;
  final String? srcTestPath;
  final String? srcTestApiName;
  final String? srcTestApiParams;
  final String? srcTestDbName;     // ✅ DB Specific
  final String? srcTestDbSchema;   // ✅ DB Specific
  final String? srcTestAllowedExt; // ✅ File Upload Specific
  final int? srcTestMaxSize;       // ✅ File Upload Specific

  // =========================================================
  // 📥 TARGET CONFIGURATION
  // =========================================================
  final String tgtType; // DB, SFTP, API, FILE, NON

  // --- Target: Production Environment ---
  final String? tgtProdHost;
  final int? tgtProdPort;
  final String? tgtProdUser;
  final String? tgtProdPass;
  final String? tgtProdPath;
  final String? tgtProdApiName;
  final String? tgtProdApiParams;
  final String? tgtProdDbName;     // ✅ DB Specific
  final String? tgtProdDbSchema;   // ✅ DB Specific
  final String? tgtProdAllowedExt; // ✅ File Upload Specific
  final int? tgtProdMaxSize;       // ✅ File Upload Specific

  // --- Target: Test Environment ---
  final String? tgtTestHost;
  final int? tgtTestPort;
  final String? tgtTestUser;
  final String? tgtTestPass;
  final String? tgtTestPath;
  final String? tgtTestApiName;
  final String? tgtTestApiParams;
  final String? tgtTestDbName;     // ✅ DB Specific
  final String? tgtTestDbSchema;   // ✅ DB Specific
  final String? tgtTestAllowedExt; // ✅ File Upload Specific
  final int? tgtTestMaxSize;       // ✅ File Upload Specific

  OperationModel({
    this.id,
    required this.code,
    required this.name,
    this.iconName,
    this.description,
    this.isActive = true,

    // Source Init
    this.srcType = 'DB',
    this.srcProdHost, this.srcProdPort, this.srcProdUser, this.srcProdPass, this.srcProdPath, this.srcProdApiName, this.srcProdApiParams, this.srcProdDbName, this.srcProdDbSchema, this.srcProdAllowedExt, this.srcProdMaxSize,
    this.srcTestHost, this.srcTestPort, this.srcTestUser, this.srcTestPass, this.srcTestPath, this.srcTestApiName, this.srcTestApiParams, this.srcTestDbName, this.srcTestDbSchema, this.srcTestAllowedExt, this.srcTestMaxSize,

    // Target Init
    this.tgtType = 'SFTP',
    this.tgtProdHost, this.tgtProdPort, this.tgtProdUser, this.tgtProdPass, this.tgtProdPath, this.tgtProdApiName, this.tgtProdApiParams, this.tgtProdDbName, this.tgtProdDbSchema, this.tgtProdAllowedExt, this.tgtProdMaxSize,
    this.tgtTestHost, this.tgtTestPort, this.tgtTestUser, this.tgtTestPass, this.tgtTestPath, this.tgtTestApiName, this.tgtTestApiParams, this.tgtTestDbName, this.tgtTestDbSchema, this.tgtTestAllowedExt, this.tgtTestMaxSize,
  });

  // تحويل من JSON (قادم من قاعدة البيانات / الباكيند)
  factory OperationModel.fromJson(Map<String, dynamic> json) {
    return OperationModel(
      id: json['OP_ID'],
      code: json['OP_CODE'],
      name: json['OP_NAME'],
      iconName: json['ICON_NAME'],
      description: json['DESCRIPTION'],
      isActive: (json['IS_ACTIVE'] == 1),

      // --- Source ---
      srcType: json['SRC_TYPE'] ?? 'DB',

      // Source Prod
      srcProdHost: json['SRC_PROD_HOST'], srcProdPort: json['SRC_PROD_PORT'], srcProdUser: json['SRC_PROD_USER'], srcProdPass: json['SRC_PROD_PASS'],
      srcProdPath: json['SRC_PROD_PATH'], srcProdApiName: json['SRC_PROD_API_NAME'], srcProdApiParams: json['SRC_PROD_API_PARAMS'],
      srcProdDbName: json['SRC_PROD_DB_NAME'], srcProdDbSchema: json['SRC_PROD_DB_SCHEMA'],
      srcProdAllowedExt: json['SRC_PROD_ALLOWED_EXT'], srcProdMaxSize: json['SRC_PROD_MAX_SIZE'],

      // Source Test
      srcTestHost: json['SRC_TEST_HOST'], srcTestPort: json['SRC_TEST_PORT'], srcTestUser: json['SRC_TEST_USER'], srcTestPass: json['SRC_TEST_PASS'],
      srcTestPath: json['SRC_TEST_PATH'], srcTestApiName: json['SRC_TEST_API_NAME'], srcTestApiParams: json['SRC_TEST_API_PARAMS'],
      srcTestDbName: json['SRC_TEST_DB_NAME'], srcTestDbSchema: json['SRC_TEST_DB_SCHEMA'],
      srcTestAllowedExt: json['SRC_TEST_ALLOWED_EXT'], srcTestMaxSize: json['SRC_TEST_MAX_SIZE'],

      // --- Target ---
      tgtType: json['TGT_TYPE'] ?? 'SFTP',

      // Target Prod
      tgtProdHost: json['TGT_PROD_HOST'], tgtProdPort: json['TGT_PROD_PORT'], tgtProdUser: json['TGT_PROD_USER'], tgtProdPass: json['TGT_PROD_PASS'],
      tgtProdPath: json['TGT_PROD_PATH'], tgtProdApiName: json['TGT_PROD_API_NAME'], tgtProdApiParams: json['TGT_PROD_API_PARAMS'],
      tgtProdDbName: json['TGT_PROD_DB_NAME'], tgtProdDbSchema: json['TGT_PROD_DB_SCHEMA'],
      tgtProdAllowedExt: json['TGT_PROD_ALLOWED_EXT'], tgtProdMaxSize: json['TGT_PROD_MAX_SIZE'],

      // Target Test
      tgtTestHost: json['TGT_TEST_HOST'], tgtTestPort: json['TGT_TEST_PORT'], tgtTestUser: json['TGT_TEST_USER'], tgtTestPass: json['TGT_TEST_PASS'],
      tgtTestPath: json['TGT_TEST_PATH'], tgtTestApiName: json['TGT_TEST_API_NAME'], tgtTestApiParams: json['TGT_TEST_API_PARAMS'],
      tgtTestDbName: json['TGT_TEST_DB_NAME'], tgtTestDbSchema: json['TGT_TEST_DB_SCHEMA'],
      tgtTestAllowedExt: json['TGT_TEST_ALLOWED_EXT'], tgtTestMaxSize: json['TGT_TEST_MAX_SIZE'],
    );
  }

  // تحويل إلى JSON (لإرساله للباكيند)
  Map<String, dynamic> toJson() {
    return {
      'code': code, 'name': name, 'icon': iconName, 'desc': description, 'isActive': isActive,

      // --- Source ---
      'srcType': srcType,
      // Source Prod
      'srcProdHost': srcProdHost, 'srcProdPort': srcProdPort, 'srcProdUser': srcProdUser, 'srcProdPass': srcProdPass,
      'srcProdPath': srcProdPath, 'srcProdApiName': srcProdApiName, 'srcProdApiParams': srcProdApiParams,
      'srcProdDbName': srcProdDbName, 'srcProdDbSchema': srcProdDbSchema,
      'srcProdAllowedExt': srcProdAllowedExt, 'srcProdMaxSize': srcProdMaxSize,

      // Source Test
      'srcTestHost': srcTestHost, 'srcTestPort': srcTestPort, 'srcTestUser': srcTestUser, 'srcTestPass': srcTestPass,
      'srcTestPath': srcTestPath, 'srcTestApiName': srcTestApiName, 'srcTestApiParams': srcTestApiParams,
      'srcTestDbName': srcTestDbName, 'srcTestDbSchema': srcTestDbSchema,
      'srcTestAllowedExt': srcTestAllowedExt, 'srcTestMaxSize': srcTestMaxSize,

      // --- Target ---
      'tgtType': tgtType,
      // Target Prod
      'tgtProdHost': tgtProdHost, 'tgtProdPort': tgtProdPort, 'tgtProdUser': tgtProdUser, 'tgtProdPass': tgtProdPass,
      'tgtProdPath': tgtProdPath, 'tgtProdApiName': tgtProdApiName, 'tgtProdApiParams': tgtProdApiParams,
      'tgtProdDbName': tgtProdDbName, 'tgtProdDbSchema': tgtProdDbSchema,
      'tgtProdAllowedExt': tgtProdAllowedExt, 'tgtProdMaxSize': tgtProdMaxSize,

      // Target Test
      'tgtTestHost': tgtTestHost, 'tgtTestPort': tgtTestPort, 'tgtTestUser': tgtTestUser, 'tgtTestPass': tgtTestPass,
      'tgtTestPath': tgtTestPath, 'tgtTestApiName': tgtTestApiName, 'tgtTestApiParams': tgtTestApiParams,
      'tgtTestDbName': tgtTestDbName, 'tgtTestDbSchema': tgtTestDbSchema,
      'tgtTestAllowedExt': tgtTestAllowedExt, 'tgtTestMaxSize': tgtTestMaxSize,
    };
  }
}