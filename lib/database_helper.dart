import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

typedef BagRow = Map<String, dynamic>;
typedef UserRow = Map<String, dynamic>;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  // Bags table schema
  static const String tableBags = 'bags';
  static const String colBagId = 'bag_id';
  static const String colBagName = 'bag_name';
  static const String colCategory = 'category';
  static const String colPrice = 'price';
  static const String colStock = 'stock';
  static const String colImageUri = 'image_uri';

  // Users table schema
  static const String tableUsers = 'users';
  static const String colUserId = 'id';
  static const String colUserEmail = 'email';
  static const String colUserPassword = 'password';
  static const String colUserRole = 'role';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sheikhathsn_store.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableUsers (
        $colUserId INTEGER PRIMARY KEY AUTOINCREMENT,
        $colUserEmail TEXT UNIQUE NOT NULL,
        $colUserPassword TEXT NOT NULL,
        $colUserRole TEXT NOT NULL DEFAULT 'Customer'
      )
    ''');
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableBags (
        $colBagId TEXT PRIMARY KEY,
        $colBagName TEXT NOT NULL,
        $colCategory TEXT NOT NULL,
        $colPrice REAL NOT NULL,
        $colStock INTEGER NOT NULL,
        $colImageUri TEXT
      )
    ''');
    await _createUsersTable(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createUsersTable(db);
    }
  }

  // Bags CRUD operations
  Future<bool> insertBag({
    required String id,
    required String name,
    required String category,
    required double price,
    required int stock,
    required String imagePath,
  }) async {
    final db = await database;
    try {
      await db.insert(
        tableBags,
        {
          colBagId: id,
          colBagName: name,
          colCategory: category,
          colPrice: price,
          colStock: stock,
          colImageUri: imagePath,
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      return true;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) return false;
      rethrow;
    }
  }

  Future<bool> updateBag({
    required String id,
    required String name,
    required String category,
    required double price,
    required int stock,
    required String imagePath,
  }) async {
    final db = await database;
    final rows = await db.update(
      tableBags,
      {
        colBagName: name,
        colCategory: category,
        colPrice: price,
        colStock: stock,
        colImageUri: imagePath,
      },
      where: '$colBagId = ?',
      whereArgs: [id],
    );
    return rows > 0;
  }

  Future<bool> deleteBag(String id) async {
    final db = await database;
    final rows = await db.delete(
      tableBags,
      where: '$colBagId = ?',
      whereArgs: [id],
    );
    return rows > 0;
  }

  Future<List<BagRow>> getAllBags() async {
    final db = await database;
    return await db.query(tableBags);
  }

  // User authentication operations
  Future<bool> registerUser({
    required String email,
    required String password,
    String role = 'Customer',
  }) async {
    final db = await database;
    try {
      await db.insert(
        tableUsers,
        {
          colUserEmail: email.trim().toLowerCase(),
          colUserPassword: password,
          colUserRole: role,
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      return true;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) return false;
      rethrow;
    }
  }

  Future<UserRow?> loginUser({
    required String email,
    required String password,
  }) async {
    final db = await database;
    final rows = await db.query(
      tableUsers,
      where: '$colUserEmail = ? AND $colUserPassword = ?',
      whereArgs: [email.trim().toLowerCase(), password],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }
}