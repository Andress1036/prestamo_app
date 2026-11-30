import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  Database? _db;

  AppDatabase._internal();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), "prestamos_simple.db");

    return await openDatabase(
      path,
      version: 3, // súbelo a 3 para forzar migración
      onCreate: (db, version) async {
        await db.execute('''
      CREATE TABLE personas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL
      )
    ''');

        await db.execute('''
      CREATE TABLE movimientos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        personaId INTEGER NOT NULL,
        tipo TEXT NOT NULL,
        monto REAL NOT NULL,
        descripcion TEXT,
        fecha TEXT NOT NULL,
        FOREIGN KEY (personaId) REFERENCES personas(id) ON DELETE CASCADE
      )
    ''');
      },

      onUpgrade: (db, oldVersion, newVersion) async {
        // ⚠️ Nunca borrar tablas aquí: contienen los datos del usuario.
        // Cada cambio de estructura va en su propio bloque
        // "if (oldVersion < N)" y también debe reflejarse en onCreate.

        // Versiones anteriores a la 3: crea solo las tablas que falten.
        if (oldVersion < 3) {
          await db.execute('''
      CREATE TABLE IF NOT EXISTS personas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL
      )
    ''');

          await db.execute('''
      CREATE TABLE IF NOT EXISTS movimientos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        personaId INTEGER NOT NULL,
        tipo TEXT NOT NULL,
        monto REAL NOT NULL,
        descripcion TEXT,
        fecha TEXT NOT NULL,
        FOREIGN KEY (personaId) REFERENCES personas(id) ON DELETE CASCADE
      )
    ''');
        }
      },
    );
  }
}
