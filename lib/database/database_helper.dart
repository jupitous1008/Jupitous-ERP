
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance =
  DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'jupitous_erp.db');

    return openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        model TEXT NOT NULL UNIQUE,
        description TEXT,
        hsn_code TEXT,
        default_price REAL NOT NULL DEFAULT 0,
        gst_rate REAL NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        invoice_date TEXT NOT NULL,
        customer_name TEXT,
        customer_address TEXT,
        customer_phone TEXT,
        customer_gstin TEXT,
        customer_state TEXT,
        customer_state_code TEXT,
        place_of_supply TEXT,
        reverse_charge TEXT NOT NULL DEFAULT 'No',
        payment_terms TEXT,
        transport_mode TEXT,
        eway_bill_no TEXT,
        status TEXT NOT NULL DEFAULT 'draft',
        subtotal REAL NOT NULL DEFAULT 0,
        discount_total REAL NOT NULL DEFAULT 0,
        taxable_total REAL NOT NULL DEFAULT 0,
        cgst_total REAL NOT NULL DEFAULT 0,
        sgst_total REAL NOT NULL DEFAULT 0,
        igst_total REAL NOT NULL DEFAULT 0,
        round_off REAL NOT NULL DEFAULT 0,
        grand_total REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE batteries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        serial_number TEXT NOT NULL UNIQUE,
        product_id INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'available',
        dispatched_invoice_id INTEGER,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id)
          REFERENCES products(id) ON DELETE RESTRICT,
        FOREIGN KEY (dispatched_invoice_id)
          REFERENCES invoices(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE invoice_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        model_snapshot TEXT NOT NULL,
        description_snapshot TEXT,
        hsn_snapshot TEXT,
        quantity INTEGER NOT NULL,
        rate REAL NOT NULL DEFAULT 0,
        discount_percent REAL NOT NULL DEFAULT 0,
        discount_amount REAL NOT NULL DEFAULT 0,
        after_discount_rate REAL NOT NULL DEFAULT 0,
        gst_rate REAL NOT NULL DEFAULT 0,
        taxable_amount REAL NOT NULL DEFAULT 0,
        cgst_amount REAL NOT NULL DEFAULT 0,
        sgst_amount REAL NOT NULL DEFAULT 0,
        igst_amount REAL NOT NULL DEFAULT 0,
        total_amount REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (invoice_id)
          REFERENCES invoices(id) ON DELETE RESTRICT,
        FOREIGN KEY (product_id)
          REFERENCES products(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE invoice_serials (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        invoice_item_id INTEGER NOT NULL,
        battery_id INTEGER NOT NULL,
        serial_number TEXT NOT NULL,
        UNIQUE (battery_id),
        UNIQUE (invoice_id, serial_number),
        FOREIGN KEY (invoice_id)
          REFERENCES invoices(id) ON DELETE RESTRICT,
        FOREIGN KEY (invoice_item_id)
          REFERENCES invoice_items(id) ON DELETE RESTRICT,
        FOREIGN KEY (battery_id)
          REFERENCES batteries(id) ON DELETE RESTRICT
      )
    ''');

    await _createIndexes(db);
  }

  Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _addColumnIfMissing(
          db, 'products', 'description', 'TEXT');

      await _addColumnIfMissing(
          db, 'invoices', 'customer_state', 'TEXT');

      await _addColumnIfMissing(
          db, 'invoices', 'customer_state_code', 'TEXT');

      await _addColumnIfMissing(
          db, 'invoices', 'reverse_charge',
          "TEXT NOT NULL DEFAULT 'No'");

      await _addColumnIfMissing(
          db, 'invoices', 'payment_terms', 'TEXT');

      await _addColumnIfMissing(
          db, 'invoices', 'transport_mode', 'TEXT');

      await _addColumnIfMissing(
          db, 'invoices', 'eway_bill_no', 'TEXT');

      await _addColumnIfMissing(
          db, 'invoices', 'round_off',
          'REAL NOT NULL DEFAULT 0');

      await _addColumnIfMissing(
          db, 'invoice_items', 'description_snapshot', 'TEXT');

      await _addColumnIfMissing(
          db, 'invoice_items', 'discount_amount',
          'REAL NOT NULL DEFAULT 0');

      await _addColumnIfMissing(
          db, 'invoice_items', 'after_discount_rate',
          'REAL NOT NULL DEFAULT 0');
    }
  }

  Future<void> _addColumnIfMissing(
      Database db,
      String table,
      String column,
      String definition,
      ) async {
    final columns = await db.rawQuery(
      'PRAGMA table_info($table)',
    );

    final exists = columns.any(
          (item) => item['name'] == column,
    );

    if (!exists) {
      await db.execute(
        'ALTER TABLE $table ADD COLUMN $column $definition',
      );
    }
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_batteries_serial
      ON batteries(serial_number)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_batteries_status
      ON batteries(status)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_invoices_date
      ON invoices(invoice_date)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_invoice_serials_invoice
      ON invoice_serials(invoice_id)
    ''');
  }

  // ADD PRODUCT
  Future<int> insertProduct({
    required String model,
    String? description,
    String? hsnCode,
    double defaultPrice = 0,
    double gstRate = 0,
  }) async {
    final db = await database;

    return db.insert('products', {
      'model': model.trim(),
      'description': description,
      'hsn_code': hsnCode,
      'default_price': defaultPrice,
      'gst_rate': gstRate,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // GET ACTIVE PRODUCTS
  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await database;

    return db.query(
      'products',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'model ASC',
    );
  }

  // CHANGE DEFAULT PRICE AND GST
  Future<int> updateProductPrice({
    required int productId,
    required double defaultPrice,
    required double gstRate,
  }) async {
    final db = await database;

    return db.update(
      'products',
      {
        'default_price': defaultPrice,
        'gst_rate': gstRate,
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  // ADD BATTERY TO STOCK
  Future<int> insertBattery({
    required String serialNumber,
    required int productId,
  }) async {
    final db = await database;

    return db.insert('batteries', {
      'serial_number': serialNumber.trim(),
      'product_id': productId,
      'status': 'available',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // FIND BATTERY USING SERIAL NUMBER
  Future<Map<String, dynamic>?> getBatteryBySerial(
      String serialNumber,
      ) async {
    final db = await database;

    final result = await db.rawQuery('''
      SELECT batteries.*,
             products.model,
             products.description,
             products.hsn_code,
             products.default_price,
             products.gst_rate
      FROM batteries
      INNER JOIN products
        ON batteries.product_id = products.id
      WHERE batteries.serial_number = ?
      LIMIT 1
    ''', [serialNumber.trim()]);

    if (result.isEmpty) return null;

    return result.first;
  }

  // GET AVAILABLE STOCK
  Future<List<Map<String, dynamic>>> getAvailableBatteries() async {
    final db = await database;

    return db.rawQuery('''
      SELECT batteries.*,
             products.model,
             products.hsn_code
      FROM batteries
      INNER JOIN products
        ON batteries.product_id = products.id
      WHERE batteries.status = 'available'
      ORDER BY products.model ASC
    ''');
  }

  // GET SCANNED PRODUCTS GROUPED BY MODEL
  Future<List<Map<String, dynamic>>> getInvoiceProductSummary(
      List<String> serialNumbers,
      ) async {
    final db = await database;

    if (serialNumbers.isEmpty) {
      return [];
    }

    final cleanedSerials = serialNumbers
        .map((serial) => serial.trim())
        .where((serial) => serial.isNotEmpty)
        .toList();

    if (cleanedSerials.isEmpty) {
      return [];
    }

    // Prevent duplicate serial numbers in the same scan session.
    if (cleanedSerials.toSet().length != cleanedSerials.length) {
      throw Exception(
        'Duplicate serial number found in scanned products.',
      );
    }

    final placeholders =
    List.filled(cleanedSerials.length, '?').join(',');

    final rows = await db.rawQuery('''
      SELECT
        batteries.id AS battery_id,
        batteries.serial_number,
        batteries.status,
        batteries.product_id,
        products.model,
        products.description,
        products.hsn_code,
        products.default_price,
        products.gst_rate
      FROM batteries
      INNER JOIN products
        ON batteries.product_id = products.id
      WHERE batteries.serial_number IN ($placeholders)
      ORDER BY products.model ASC, batteries.serial_number ASC
    ''', cleanedSerials);

    // Check that every scanned serial exists in the database.
    if (rows.length != cleanedSerials.length) {
      final foundSerials = rows
          .map((row) => row['serial_number'].toString())
          .toSet();

      final missingSerials = cleanedSerials
          .where((serial) => !foundSerials.contains(serial))
          .toList();

      throw Exception(
        'These serial numbers are not registered in stock: '
            '${missingSerials.join(', ')}',
      );
    }

    // Only available stock can proceed to invoice.
    final unavailable = rows.where(
          (row) => row['status'] != 'available',
    ).toList();

    if (unavailable.isNotEmpty) {
      final serials = unavailable
          .map((row) => row['serial_number'].toString())
          .join(', ');

      throw Exception(
        'These products are not available in stock: $serials',
      );
    }

    // Group serial numbers model-wise.
    final Map<int, Map<String, dynamic>> grouped = {};

    for (final row in rows) {
      final productId = row['product_id'] as int;

      if (!grouped.containsKey(productId)) {
        grouped[productId] = {
          'product_id': productId,
          'model': row['model'],
          'description': row['description'],
          'hsn_code': row['hsn_code'],
          'base_price': row['default_price'],
          'gst_rate': row['gst_rate'],
          'quantity': 0,
          'serial_numbers': <String>[],
        };
      }

      grouped[productId]!['quantity'] =
          (grouped[productId]!['quantity'] as int) + 1;

      (grouped[productId]!['serial_numbers'] as List<String>)
          .add(row['serial_number'].toString());
    }

    return grouped.values.toList();
  }

  // CREATE DRAFT INVOICE
  Future<int> createDraftInvoice({
    required String invoiceNumber,
    required String invoiceDate,
    String? customerName,
    String? customerAddress,
    String? customerPhone,
    String? customerGstin,
    String? customerState,
    String? customerStateCode,
    String? placeOfSupply,
    String reverseCharge = 'No',
    String? paymentTerms,
    String? transportMode,
    String? ewayBillNo,
  }) async {
    final db = await database;

    return db.insert('invoices', {
      'invoice_number': invoiceNumber,
      'invoice_date': invoiceDate,
      'customer_name': customerName,
      'customer_address': customerAddress,
      'customer_phone': customerPhone,
      'customer_gstin': customerGstin,
      'customer_state': customerState,
      'customer_state_code': customerStateCode,
      'place_of_supply': placeOfSupply,
      'reverse_charge': reverseCharge,
      'payment_terms': paymentTerms,
      'transport_mode': transportMode,
      'eway_bill_no': ewayBillNo,
      'status': 'draft',
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
