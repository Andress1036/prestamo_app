import 'package:flutter/material.dart';
import '../data/persona.dart';
import '../repository/movimiento_repository.dart';
import '../repository/persona_repository.dart';

enum FiltroPersonas { todos, conDeuda, alDia }

class PersonaController extends ChangeNotifier {
  final PersonaRepository _repo = PersonaRepository();
  final MovimientoRepository _movimientos = MovimientoRepository();

  List<PersonaResumen> resumenes = [];
  FiltroPersonas filtro = FiltroPersonas.todos;
  bool loading = false;
  bool _cargadoAntes = false;

  String busqueda = '';

  /// Lista ya filtrada según el filtro elegido y el texto buscado.
  List<PersonaResumen> get visibles {
    final porEstado = switch (filtro) {
      FiltroPersonas.todos => resumenes,
      FiltroPersonas.conDeuda => resumenes.where((r) => r.conDeuda).toList(),
      FiltroPersonas.alDia => resumenes.where((r) => !r.conDeuda).toList(),
    };

    final q = _normalizar(busqueda.trim());
    if (q.isEmpty) return porEstado;
    return porEstado
        .where((r) => _normalizar(r.persona.nombre).contains(q))
        .toList();
  }

  void setFiltro(FiltroPersonas nuevo) {
    filtro = nuevo;
    notifyListeners();
  }

  void setBusqueda(String texto) {
    busqueda = texto;
    notifyListeners();
  }

  /// Minúsculas y sin tildes, para que "jose" encuentre a "José".
  static String _normalizar(String texto) {
    const con = 'áàäâãéèëêíìïîóòöôõúùüûñ';
    const sin = 'aaaaaeeeeiiiiooooouuuun';
    final buffer = StringBuffer();
    for (final c in texto.toLowerCase().split('')) {
      final i = con.indexOf(c);
      buffer.write(i >= 0 ? sin[i] : c);
    }
    return buffer.toString();
  }

  Future<void> loadPersonas() async {
    // El indicador de carga solo se muestra la primera vez.
    if (!_cargadoAntes) {
      loading = true;
      notifyListeners();
    }
    resumenes = await _repo.findAllConSaldo();
    _cargadoAntes = true;
    loading = false;
    notifyListeners();
  }

  Future<void> addPersona(String nombre) async {
    if (nombre.trim().isEmpty) return;
    await _repo.insertPersona(Persona(nombre: nombre.trim()));
    await loadPersonas();
  }

  Future<void> editPersona(int id, String nuevoNombre) async {
    if (nuevoNombre.trim().isEmpty) return;
    await _repo.updatePersona(Persona(id: id, nombre: nuevoNombre.trim()));
    await loadPersonas();
  }

  Future<void> deletePersona(int id) async {
    await _repo.deletePersona(id);
    await loadPersonas();
  }

  /// Deja a la persona en cero: borra sus movimientos pero la conserva.
  Future<void> limpiarMovimientos(int id) async {
    await _movimientos.deleteByPersona(id);
    await loadPersonas();
  }
}
