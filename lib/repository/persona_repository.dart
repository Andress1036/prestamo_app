import '../data/database.dart';
import '../data/persona.dart';

class PersonaRepository {
  Future<int> insertPersona(Persona p) async {
    final db = await AppDatabase.instance.database;
    return await db.insert('personas', p.toMap());
  }

  Future<List<Persona>> findAll() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query('personas', orderBy: 'nombre ASC');
    return rows.map((r) => Persona.fromMap(r)).toList();
  }

  /// Personas con su saldo y cantidad de movimientos, en una sola consulta.
  Future<List<PersonaResumen>> findAllConSaldo() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT p.id AS id, p.nombre AS nombre,
        COUNT(m.id) AS cantidad,
        COALESCE(SUM(CASE
          WHEN m.tipo = 'abono' THEN m.monto
          WHEN m.tipo = 'prestamo' THEN -m.monto
          ELSE 0 END), 0) AS saldo
      FROM personas p
      LEFT JOIN movimientos m ON m.personaId = p.id
      GROUP BY p.id, p.nombre
      ORDER BY p.nombre ASC
    ''');
    return rows
        .map((r) => PersonaResumen(
              persona: Persona(id: r['id'] as int?, nombre: r['nombre'] as String),
              saldo: (r['saldo'] as num).toDouble(),
              movimientos: r['cantidad'] as int,
            ))
        .toList();
  }

  /// Borra la persona y sus movimientos. La base no tiene las claves foráneas
  /// activadas, así que el ON DELETE CASCADE no se ejecuta solo.
  Future<void> deletePersona(int id) async {
    final db = await AppDatabase.instance.database;
    await db.transaction((txn) async {
      await txn.delete('movimientos', where: 'personaId = ?', whereArgs: [id]);
      await txn.delete('personas', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> updatePersona(Persona persona) async {
    final db = await AppDatabase.instance.database;
    await db.update('personas', persona.toMap(),
        where: 'id = ?', whereArgs: [persona.id]);
  }
}
