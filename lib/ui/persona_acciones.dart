import 'package:flutter/material.dart';

/// Opciones del menú de tres puntos de una persona.
enum PersonaMenu { editar, limpiar, eliminar }

String capitalizar(String texto) {
  final t = texto.trim();
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

class PersonaMenuButton extends StatelessWidget {
  final ValueChanged<PersonaMenu> onSelected;

  const PersonaMenuButton({super.key, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PopupMenuButton<PersonaMenu>(
      tooltip: 'Opciones',
      icon: const Icon(Icons.more_vert),
      onSelected: onSelected,
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: PersonaMenu.editar,
          child: ListTile(
            leading: Icon(Icons.edit_outlined),
            title: Text('Editar nombre'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuItem(
          value: PersonaMenu.limpiar,
          child: ListTile(
            leading: Icon(Icons.cleaning_services_outlined),
            title: Text('Limpiar movimientos'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: PersonaMenu.eliminar,
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: cs.error),
            title: Text('Eliminar persona', style: TextStyle(color: cs.error)),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

/// Pide un nombre (para crear o editar). Devuelve null si se cancela.
Future<String?> pedirNombre(
  BuildContext context, {
  required String titulo,
  String inicial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NombreDialog(titulo: titulo, inicial: inicial),
  );
}

/// Pide escribir el nombre de la persona antes de borrar sus movimientos.
Future<bool> confirmarLimpiar(
  BuildContext context, {
  required String nombre,
  required int cantidad,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _LimpiarDialog(nombre: nombre, cantidad: cantidad),
  );
  return ok ?? false;
}

Future<bool> confirmarEliminar(BuildContext context, String nombre) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Eliminar persona'),
      content: Text('¿Eliminar a $nombre? Se eliminarán sus movimientos.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class _NombreDialog extends StatefulWidget {
  final String titulo;
  final String inicial;

  const _NombreDialog({required this.titulo, required this.inicial});

  @override
  State<_NombreDialog> createState() => _NombreDialogState();
}

class _NombreDialogState extends State<_NombreDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _guardar() {
    final nombre = capitalizar(_ctrl.text);
    if (nombre.isEmpty) return;
    Navigator.pop(context, nombre);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Nombre'),
        onSubmitted: (_) => _guardar(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

class _LimpiarDialog extends StatefulWidget {
  final String nombre;
  final int cantidad;

  const _LimpiarDialog({required this.nombre, required this.cantidad});

  @override
  State<_LimpiarDialog> createState() => _LimpiarDialogState();
}

class _LimpiarDialogState extends State<_LimpiarDialog> {
  final _ctrl = TextEditingController();

  bool get _coincide =>
      _ctrl.text.trim().toLowerCase() == widget.nombre.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final n = widget.cantidad;
    final movimientos = n == 1 ? '1 movimiento' : '$n movimientos';

    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: cs.error, size: 32),
      title: const Text('Limpiar movimientos'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Se borrarán $movimientos de ${widget.nombre} y su saldo quedará '
            'en \$0. La persona se conserva. Esta acción no se puede deshacer.',
          ),
          const SizedBox(height: 16),
          Text('Escribe "${widget.nombre}" para confirmar'),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Nombre',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _coincide ? () => Navigator.pop(context, true) : null,
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
          ),
          child: const Text('Limpiar'),
        ),
      ],
    );
  }
}
