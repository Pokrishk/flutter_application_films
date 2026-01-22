import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'movie.dart';

class MovieDb {
  MovieDb._();
  static final MovieDb instance = MovieDb._();

  static const _dbName = 'movies.db';
  static const _dbVersion = 1;

  static const table = 'movies';

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            year INTEGER,
            genre TEXT,
            imagePath TEXT
          );
        ''');
      },
    );
    return _db!;
  }

  Future<int> insertMovie(Movie movie) async {
    final db = await database;
    return db.insert(table, movie.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Movie>> getAllMovies() async {
    final db = await database;
    final rows = await db.query(table, orderBy: 'id DESC');
    return rows.map(Movie.fromMap).toList();
  }

  Future<int> updateMovie(Movie movie) async {
    final db = await database;
    if (movie.id == null) throw ArgumentError('Movie.id is null');
    return db.update(
      table,
      movie.toMap(),
      where: 'id = ?',
      whereArgs: [movie.id],
    );
  }

  Future<int> deleteMovie(int id) async {
    final db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }
}
