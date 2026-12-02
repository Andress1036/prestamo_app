class Persona {
  int? id;
  String nombre;

  Persona({this.id, required this.nombre});

  Map<String, dynamic> toMap() {
    return {'id': id, 'nombre': nombre};
  }

  factory Persona.fromMap(Map<String, dynamic> map) {
    return Persona(id: map['id'] as int?, nombre: map['nombre'] as String);
  }
}

/// Una persona junto con su saldo, calculado en la misma consulta que la lista.
class PersonaResumen {
  final Persona persona;

  /// Abonos menos préstamos. Negativo significa que la persona debe.
  final double saldo;
  final int movimientos;

  const PersonaResumen({
    required this.persona,
    required this.saldo,
    required this.movimientos,
  });

  bool get conDeuda => saldo < -0.005;
  bool get aFavor => saldo > 0.005;
}
