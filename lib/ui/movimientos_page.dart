import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/movimiento_controller.dart';
import '../controllers/persona_controller.dart';
import '../data/movimiento.dart';
import 'formato.dart';
import 'persona_acciones.dart';

enum _MovimientoMenu { editar, borrar }

class MovimientosPage extends StatefulWidget {
  final int personaId;
  final String personaName;

  const MovimientosPage({
    super.key,
    required this.personaId,
    required this.personaName,
  });

  @override
  State<MovimientosPage> createState() => _MovimientosPageState();
}

class _MovimientosPageState extends State<MovimientosPage> {
  late String _nombre = widget.personaName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<MovimientoController>(
        context,
        listen: false,
      ).cargarMovimientos(widget.personaId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = Provider.of<MovimientoController>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    final rojo = isDark ? Colors.red.shade300 : Colors.red.shade700;
    final verde = isDark ? Colors.green.shade300 : Colors.green.shade700;

    return Scaffold(
      appBar: AppBar(
        title: Text(_nombre),
        actions: [PersonaMenuButton(onSelected: _onMenuPersona)],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openAddDialog(tipo: 'prestamo'),
                  icon: const Icon(Icons.call_made),
                  label: const Text('Préstamo'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openAddDialog(tipo: 'abono'),
                  icon: const Icon(Icons.call_received),
                  label: const Text('Abono'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: c.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _Resumen(
                  total: c.total,
                  prestado: c.totalPrestado,
                  abonado: c.totalAbonado,
                  rojo: rojo,
                  verde: verde,
                ),
                Expanded(
                  child: c.movimientos.isEmpty
                      ? Center(
                          child: Text(
                            'No hay movimientos',
                            style: TextStyle(color: cs.outline),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          itemCount: c.movimientos.length,
                          itemBuilder: (_, i) =>
                              _fila(c.movimientos[i], rojo, verde),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _fila(Movimiento m, Color rojo, Color verde) {
    final cs = Theme.of(context).colorScheme;
    final isPrestamo = m.tipo == 'prestamo';
    final color = isPrestamo ? rojo : verde;
    final fecha = '${m.fecha.day}/${m.fecha.month}/${m.fecha.year}';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 6),
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(
                isPrestamo ? Icons.call_made : Icons.call_received,
                color: color,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.descripcion.isEmpty
                        ? (isPrestamo ? 'Préstamo' : 'Abono')
                        : m.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    fecha,
                    style: TextStyle(fontSize: 12, color: cs.outline),
                  ),
                ],
              ),
            ),
            Text(
              '${isPrestamo ? "−" : "+"} \$${formatoMonto.format(m.monto)}',
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
            PopupMenuButton<_MovimientoMenu>(
              tooltip: 'Opciones',
              icon: const Icon(Icons.more_vert),
              onSelected: (op) {
                switch (op) {
                  case _MovimientoMenu.editar:
                    _openEditDialog(m);
                  case _MovimientoMenu.borrar:
                    _confirmDelete(m);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: _MovimientoMenu.editar,
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Editar'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: _MovimientoMenu.borrar,
                  child: ListTile(
                    leading: Icon(Icons.delete_outline, color: cs.error),
                    title: Text('Borrar', style: TextStyle(color: cs.error)),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------
  // MENÚ DE LA PERSONA
  // ------------------------------

  Future<void> _onMenuPersona(PersonaMenu op) async {
    final personas = Provider.of<PersonaController>(context, listen: false);
    final movimientos =
        Provider.of<MovimientoController>(context, listen: false);

    switch (op) {
      case PersonaMenu.editar:
        final nombre = await pedirNombre(
          context,
          titulo: 'Editar persona',
          inicial: _nombre,
        );
        if (nombre == null) return;
        await personas.editPersona(widget.personaId, nombre);
        if (!mounted) return;
        setState(() => _nombre = nombre);

      case PersonaMenu.limpiar:
        if (movimientos.movimientos.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$_nombre no tiene movimientos')),
          );
          return;
        }
        final ok = await confirmarLimpiar(
          context,
          nombre: _nombre,
          cantidad: movimientos.movimientos.length,
        );
        if (!ok) return;
        await personas.limpiarMovimientos(widget.personaId);
        await movimientos.cargarMovimientos(widget.personaId);

      case PersonaMenu.eliminar:
        final ok = await confirmarEliminar(context, _nombre);
        if (!ok) return;
        await personas.deletePersona(widget.personaId);
        if (!mounted) return;
        Navigator.pop(context);
    }
  }

  // ------------------------------
  // DIALOGS DE MOVIMIENTOS
  // ------------------------------

  Future<void> _openAddDialog({required String tipo}) async {
    final datos = await showDialog<({double monto, String descripcion})>(
      context: context,
      builder: (_) => _MovimientoDialog(
        titulo: tipo == 'prestamo' ? 'Nuevo préstamo' : 'Nuevo abono',
      ),
    );
    if (datos == null || !mounted) return;

    final controller =
        Provider.of<MovimientoController>(context, listen: false);
    if (tipo == 'prestamo') {
      await controller.agregarPrestamo(
          widget.personaId, datos.monto, datos.descripcion);
    } else {
      await controller.agregarAbono(
          widget.personaId, datos.monto, datos.descripcion);
    }
  }

  Future<void> _openEditDialog(Movimiento m) async {
    final datos = await showDialog<({double monto, String descripcion})>(
      context: context,
      builder: (_) => _MovimientoDialog(
        titulo: m.tipo == 'prestamo' ? 'Editar préstamo' : 'Editar abono',
        montoInicial: m.monto,
        descripcionInicial: m.descripcion,
      ),
    );
    if (datos == null || !mounted) return;

    await Provider.of<MovimientoController>(context, listen: false)
        .editarMovimiento(
      m.id!,
      datos.monto,
      datos.descripcion,
      widget.personaId,
    );
  }

  Future<void> _confirmDelete(Movimiento m) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar movimiento'),
        content: const Text('¿Eliminar este movimiento?'),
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

    if (confirmed != true || !mounted) return;
    await Provider.of<MovimientoController>(context, listen: false)
        .borrarMovimiento(m.id!, widget.personaId);
  }
}

class _Resumen extends StatelessWidget {
  final double total;
  final double prestado;
  final double abonado;
  final Color rojo;
  final Color verde;

  const _Resumen({
    required this.total,
    required this.prestado,
    required this.abonado,
    required this.rojo,
    required this.verde,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final String etiqueta;
    final String valor;
    if (total < -0.005) {
      etiqueta = 'Debe';
      valor = '\$${formatoMonto.format(total.abs())}';
    } else if (total > 0.005) {
      etiqueta = 'A favor';
      valor = '\$${formatoMonto.format(total)}';
    } else {
      etiqueta = 'Saldo';
      valor = 'Al día';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: TextStyle(color: cs.outline)),
          Text(
            valor,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: total < -0.005 ? rojo : verde,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Prestado \$${formatoMonto.format(prestado)}',
                  style: TextStyle(fontWeight: FontWeight.w600, color: rojo),
                ),
              ),
              Expanded(
                child: Text(
                  'Abonado \$${formatoMonto.format(abonado)}',
                  textAlign: TextAlign.end,
                  style: TextStyle(fontWeight: FontWeight.w600, color: verde),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Diálogo para crear o editar un movimiento (monto y descripción).
class _MovimientoDialog extends StatefulWidget {
  final String titulo;
  final double? montoInicial;
  final String descripcionInicial;

  const _MovimientoDialog({
    required this.titulo,
    this.montoInicial,
    this.descripcionInicial = '',
  });

  @override
  State<_MovimientoDialog> createState() => _MovimientoDialogState();
}

class _MovimientoDialogState extends State<_MovimientoDialog> {
  late final TextEditingController _monto = TextEditingController(
    text: widget.montoInicial == null
        ? ''
        : formatoMonto.format(widget.montoInicial),
  );
  late final TextEditingController _desc =
      TextEditingController(text: widget.descripcionInicial);
  final _descFocus = FocusNode();

  @override
  void dispose() {
    _monto.dispose();
    _desc.dispose();
    _descFocus.dispose();
    super.dispose();
  }

  void _guardar() {
    final monto = parseMonto(_monto.text);
    if (monto == null || monto <= 0) return;
    Navigator.pop(context, (monto: monto, descripcion: _desc.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _monto,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [MontoInputFormatter()],
            textInputAction: TextInputAction.next,
            onEditingComplete: _descFocus.requestFocus,
            decoration: const InputDecoration(
              labelText: 'Monto',
              prefixText: '\$ ',
            ),
          ),
          TextField(
            controller: _desc,
            focusNode: _descFocus,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _guardar(),
            decoration: const InputDecoration(labelText: 'Descripción'),
          ),
        ],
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
