import 'package:sqflite/sqflite.dart';

import 'dart:convert';

import '../polverine/polverine_reading.dart';

class EnvironmentalDatabase {
  Database? _database;

  Future<void> open() async {
    _database ??= await openDatabase(
      'polverine_companion.db',
      version: 2,
      onCreate: (database, _) async {
        await database.execute('''
          CREATE TABLE environmental_readings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp INTEGER NOT NULL,
            topic TEXT NOT NULL,
            sensor_id TEXT NOT NULL,
            runtime_seconds REAL,
            pm10 REAL,
            pm25 REAL,
            pm1 REAL,
            obstructed INTEGER,
            out_of_range INTEGER,
            temperature REAL,
            pressure REAL,
            humidity REAL,
            iaq REAL,
            iaq_accuracy REAL,
            co2 REAL,
            voc REAL,
            latitude REAL,
            longitude REAL,
            location_timestamp INTEGER
          )
        ''');
        await database.execute(
          'CREATE INDEX environmental_readings_timestamp '
          'ON environmental_readings(timestamp)',
        );
      },
      onUpgrade: (database, oldVersion, _) async {
        if (oldVersion < 2) {
          await database.execute(
            'ALTER TABLE environmental_readings ADD COLUMN latitude REAL',
          );
          await database.execute(
            'ALTER TABLE environmental_readings ADD COLUMN longitude REAL',
          );
          await database.execute(
            'ALTER TABLE environmental_readings '
            'ADD COLUMN location_timestamp INTEGER',
          );
        }
      },
    );
  }

  Future<void> insert(PolverineReading reading) async {
    final database = _database;
    if (database == null) {
      throw StateError('The environmental database is not open.');
    }
    await database.insert(
      'environmental_readings',
      reading.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<PolverineReading>> loadLatest({int limit = 100}) async {
    final database = _database;
    if (database == null) {
      throw StateError('The environmental database is not open.');
    }

    final rows = await database.query(
      'environmental_readings',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return rows
        .map((row) => PolverineReading.fromMap(row))
        .toList(growable: false)
        .reversed
        .toList(growable: false);
  }

  Future<String> exportFullDatabaseJson() async {
    final database = _database;
    if (database == null) {
      throw StateError('The environmental database is not open.');
    }
    final rows = await database.query(
      'environmental_readings',
      orderBy: 'timestamp ASC, id ASC',
    );
    return jsonEncode({
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'database': 'polverine_companion.db',
      'table': 'environmental_readings',
      'row_count': rows.length,
      'readings': rows,
    });
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
