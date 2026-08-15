import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/collection.dart';
import '../models/supplier.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();
  static Database? _database;

  // ============================================================
  // DATABASE GETTER
  // ============================================================

  Future<Database> get database async {
    if (_database!= null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // ============================================================
  // INIT DATABASE
  // ============================================================

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'waste_glass.db');
    return await openDatabase(
      path,
      version: 6, 
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // ============================================================
  // CREATE DATABASE
  // ============================================================

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE collections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sessionId INTEGER NOT NULL,
        supplierId TEXT NOT NULL,
        clearGlassKg REAL NOT NULL DEFAULT 0.0,
        colouredGlassKg REAL NOT NULL DEFAULT 0.0,
        condition TEXT NOT NULL DEFAULT 'Good',
        collectionDate TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        synced INTEGER NOT NULL DEFAULT 0,
        was_offline INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE trip_data (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sessionId INTEGER NOT NULL,
        totalDistance REAL NOT NULL DEFAULT 0.0,
        remainingStops INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE trip_suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sessionId INTEGER NOT NULL,
        supplierId TEXT NOT NULL,
        name TEXT NOT NULL,
        latitude REAL NOT NULL DEFAULT 0.0,
        longitude REAL NOT NULL DEFAULT 0.0,
        expectedQuantity REAL NOT NULL DEFAULT 0.0,
        stopOrder INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'Pending',
        collectedAmount REAL NOT NULL DEFAULT 0.0,
        distanceFromPrevious REAL NOT NULL DEFAULT 0.0
      )
    ''');
  }

  // ============================================================
  // DATABASE UPGRADE
  // ============================================================

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 5) {
      await db.execute('DROP TABLE IF EXISTS collections');
      await db.execute('DROP TABLE IF EXISTS trip_data');
      await db.execute('DROP TABLE IF EXISTS trip_suppliers');
      await _onCreate(db, newVersion);
    }
  }

  // ============================================================
  // INSERT COLLECTION
  // ============================================================

  Future<int> insertCollection(CollectionRecord record, {required bool isOffline}) async {
    final db = await database;
    return await db.insert('collections', {
      'sessionId': int.parse(record.sessionId),
      'supplierId': record.supplierId,
      'clearGlassKg': record.clearGlassKg,
      'colouredGlassKg': record.colouredGlassKg,
      'condition': record.condition,
      'collectionDate': record.collectionDate.toIso8601String(),
      'synced': isOffline? 0 : 1,
      'was_offline': isOffline? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ============================================================
  // UPDATE COLLECTION
  // ============================================================

  Future<int> updateCollection(int id, CollectionRecord record) async {
    final db = await database;
    return await db.update('collections', {
      'clearGlassKg': record.clearGlassKg,
      'colouredGlassKg': record.colouredGlassKg,
      'condition': record.condition,
      'synced': 0,
      'was_offline': 1,
    }, where: 'id =?', whereArgs: [id]);
  }

  // ============================================================
  // GET ALL COLLECTIONS
  // ============================================================

  Future<List<Map<String, dynamic>>> getCollections() async {
    final db = await database;
    return await db.query('collections', orderBy: 'collectionDate DESC');
  }

  // ============================================================
  // GET UNSYNCED COLLECTIONS
  // ============================================================

  Future<List<Map<String, dynamic>>> getUnsyncedCollections() async {
    final db = await database;
    return await db.query('collections', where: 'synced =? AND was_offline =?', whereArgs: [0, 1], orderBy: 'collectionDate ASC');
  }

  // ============================================================
  // MARK COLLECTION AS SYNCED
  // ============================================================

  Future<int> markAsSynced(int id) async {
    final db = await database;
    return await db.update('collections', {'synced': 1}, where: 'id =?', whereArgs: [id]);
  }

  // ============================================================
  // GET PENDING OFFLINE COUNT
  // ============================================================

  Future<int> getPendingOfflineCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM collections WHERE synced = 0 AND was_offline = 1');
    return Sqflite.firstIntValue(result)?? 0;
  }

  // ============================================================
  // GET SYNCED OFFLINE COUNT
  // ============================================================

  Future<int> getSyncedOfflineCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM collections WHERE synced = 1 AND was_offline = 1');
    return Sqflite.firstIntValue(result)?? 0;
  }

  // ============================================================
  // SAVE TRIP DATA
  // ============================================================

  Future<void> saveTripData(TripData tripData) async {
    final db = await database;
    await db.delete('trip_data');
    await db.delete('trip_suppliers');
    await db.insert('trip_data', {
      'sessionId': tripData.sessionId,
      'totalDistance': tripData.totalDistance,
      'remainingStops': tripData.remainingStops,
    });
    for (final supplier in tripData.stops) {
      await db.insert('trip_suppliers', {
        'sessionId': tripData.sessionId,
        'supplierId': supplier.supplierId,
        'name': supplier.name,
        'latitude': supplier.latitude,
        'longitude': supplier.longitude,
        'expectedQuantity': supplier.expectedQuantity,
        'stopOrder': supplier.stopOrder,
        'status': supplier.status,
        'collectedAmount': supplier.collectedAmount,
        'distanceFromPrevious': supplier.distanceFromPrevious,
      });
    }
    print('✅ Trip data saved locally');
  }

  // ============================================================
  // UPDATE SUPPLIER STATUS - << MEKA ADD KALE
  // ============================================================

  Future<void> updateSupplierStatus(int sessionId, String supplierId, String newStatus, double collectedAmount) async {
    final db = await database;

    // 1. Supplier completed 
    await db.update('trip_suppliers',
      {'status': newStatus, 'collectedAmount': collectedAmount},
      where: 'sessionId =? AND supplierId =?',
      whereArgs: [sessionId, supplierId]
    );

    // 2. Next supplier 'next' 
    final current = await db.query('trip_suppliers',
      where: 'sessionId =? AND supplierId =?',
      whereArgs: [sessionId, supplierId]
    );

    if(current.isNotEmpty){
      int currentOrder = current.first['stopOrder'] as int;
      await db.update('trip_suppliers',
        {'status': 'next'},
        where: 'sessionId =? AND stopOrder =?',
        whereArgs: [sessionId, currentOrder + 1]
      );
    }
    print('💾 Supplier $supplierId status updated to $newStatus in DB');
  }

  // ============================================================
  // UPDATE TRIP DATA 
  // ============================================================

  Future<void> updateTripData(TripData tripData) async {
    final db = await database;
    await db.delete('trip_suppliers');
    for (final supplier in tripData.stops) {
      await db.insert('trip_suppliers', {
        'sessionId': tripData.sessionId,
        'supplierId': supplier.supplierId,
        'name': supplier.name,
        'latitude': supplier.latitude,
        'longitude': supplier.longitude,
        'expectedQuantity': supplier.expectedQuantity,
        'stopOrder': supplier.stopOrder,
        'status': supplier.status,
        'collectedAmount': supplier.collectedAmount,
        'distanceFromPrevious': supplier.distanceFromPrevious,
      });
    }
    print('✅ Trip data updated locally');
  }

  // ============================================================
  // GET LAST TRIP DATA
  // ============================================================

  Future<TripData?> getLastTripData() async {
    final db = await database;
    final tripResult = await db.query('trip_data', orderBy: 'id DESC', limit: 1);
    if (tripResult.isEmpty) {
      return null;
    }
    final trip = tripResult.first;
    final int sessionId = (trip['sessionId'] as num).toInt();
    final supplierResult = await db.query('trip_suppliers', where: 'sessionId =?', whereArgs: [sessionId], orderBy: 'stopOrder ASC');
    final List<Supplier> stops = supplierResult.map((row) {
      return Supplier(
        supplierId: row['supplierId'].toString(),
        name: row['name'].toString(),
        latitude: (row['latitude'] as num?)?.toDouble()?? 0.0,
        longitude: (row['longitude'] as num?)?.toDouble()?? 0.0,
        expectedQuantity: (row['expectedQuantity'] as num?)?.toDouble()?? 0.0,
        stopOrder: (row['stopOrder'] as num?)?.toInt()?? 0,
        status: row['status'].toString(),
        collectedAmount: (row['collectedAmount'] as num?)?.toDouble()?? 0.0,
        distanceFromPrevious: (row['distanceFromPrevious'] as num?)?.toDouble()?? 0.0,
      );
    }).toList();
    return TripData(
      sessionId: sessionId,
      totalDistance: (trip['totalDistance'] as num?)?.toDouble()?? 0.0,
      remainingStops: (trip['remainingStops'] as num?)?.toInt()?? stops.length,
      stops: stops,
    );
  }

  // ============================================================
  // RESET TRIP FOR NEW DAY
  // ============================================================

  Future<void> resetTripForNewDay() async {
    final db = await database;
    await db.delete('collections');
    await db.delete('trip_data');
    await db.delete('trip_suppliers');
    await db.execute("DELETE FROM sqlite_sequence WHERE name='collections'");
    await db.execute("DELETE FROM sqlite_sequence WHERE name='trip_data'");
    await db.execute("DELETE FROM sqlite_sequence WHERE name='trip_suppliers'");
    print("✅ Local DB reset for new day");
  }

  // ============================================================
  // RESET ENTIRE SQLITE DATABASE
  // ============================================================

  Future<void> resetDatabase() async {
    if (_database!= null) {
      await _database!.close();
      _database = null;
    }
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'waste_glass.db');
    await deleteDatabase(path);
    _database = await _initDatabase();
  }
}