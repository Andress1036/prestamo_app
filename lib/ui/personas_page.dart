import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/persona_controller.dart';
import '../controllers/movimiento_controller.dart';
import '../data/persona.dart';
import 'formato.dart';
import 'movimientos_page.dart';
import 'persona_acciones.dart';

class PersonasPage extends StatefulWidget {
  final VoidCallback onToggleTheme;

  const PersonasPage({super.key, required this.onToggleTheme});

  @override
  State<PersonasPage> createState() => _PersonasPageState();
}

class _PersonasPageState extends State<PersonasPage> {
  final _busquedaCtrl = TextEditingController();
  bool _buscando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PersonaController>(context, listen: false).loadPersonas();
    });
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  void _alternarBusqueda() {
    final ctrl = Provider.of<PersonaController>(context, listen: false);
    setState(() => _buscando = !_buscando);
    if (!_buscando) {
      _busquedaCtrl.clear();
      ctrl.setBusqueda('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final personaCtrl = Provider.of<PersonaController>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: _buscando
            ? TextField(
                controller: _busquedaCtrl,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Buscar persona',
                  border: InputBorder.none,
                ),
                onChanged: personaCtrl.setBusqueda,
              )
            : const Text('Préstamos'),
        actions: [
          IconButton(
            tooltip: _buscando ? 'Cerrar búsqueda' : 'Buscar',
            icon: Icon(_buscando ? Icons.close : Icons.search),
            onPressed: _alternarBusqueda,
          ),
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _agregarPersona,
            icon: const Icon(Icons.add),
            label: const Text('Nueva persona'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
      body: personaCtrl.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _Filtros(
                  actual: personaCtrl.filtro,
                  onChanged: personaCtrl.setFiltro,
                ),
                Expanded(child: _lista(personaCtrl, isDark)),
              ],
            ),
    );
  }

  Widget _lista(PersonaController ctrl, bool isDark) {
    final items = ctrl.visibles;

    if (items.isEmpty) {
      final mensaje = ctrl.busqueda.trim().isNotEmpty
          ? 'No hay resultados para "${ctrl.busqueda.trim()}"'
          : switch (ctrl.filtro) {
              FiltroPersonas.todos => 'Agrega a la primera persona',
              FiltroPersonas.conDeuda => 'Nadie tiene deuda ahora',
              FiltroPersonas.alDia => 'Nadie está al día todavía',
            };
      return Center(
        child: Text(
          mensaje,
          style: TextStyle(color: Theme.of(context).colorScheme.outline),
        ),
      );
    }

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) => _fila(items[i], isDark),
    );
  }

  Widget _fila(PersonaResumen r, bool isDark) {
    final p = r.persona;
    final cs = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      leading: CircleAvatar(
        backgroundColor: cs.primaryContainer,
        foregroundColor: cs.onPrimaryContainer,
        child: Text(
          p.nombre.isNotEmpty ? p.nombre[0].toUpperCase() : '?',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(
        p.nombre,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        r.movimientos == 1 ? '1 movimiento' : '${r.movimientos} movimientos',
      ),
      onTap: () => _abrirMovimientos(p),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Saldo(resumen: r, isDark: isDark),
          PersonaMenuButton(onSelected: (op) => _onMenu(op, r)),
        ],
      ),
    );
  }

  Future<void> _abrirMovimientos(Persona p) async {
    final personas = Provider.of<PersonaController>(context, listen: false);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => MovimientoController()),
          ],
          child: MovimientosPage(personaId: p.id!, personaName: p.nombre),
        ),
      ),
    );
    // Al volver se actualizan saldos y filtros con lo que se haya movido.
    await personas.loadPersonas();
  }

  Future<void> _agregarPersona() async {
    final nombre = await pedirNombre(context, titulo: 'Nueva persona');
    if (nombre == null || !mounted) return;
    await Provider.of<PersonaController>(context, listen: false)
        .addPersona(nombre);
  }

  Future<void> _onMenu(PersonaMenu op, PersonaResumen r) async {
    final ctrl = Provider.of<PersonaController>(context, listen: false);
    final p = r.persona;

    switch (op) {
      case PersonaMenu.editar:
        final nombre = await pedirNombre(
          context,
          titulo: 'Editar persona',
          inicial: p.nombre,
        );
        if (nombre == null) return;
        await ctrl.editPersona(p.id!, nombre);

      case PersonaMenu.limpiar:
        if (r.movimientos == 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${p.nombre} no tiene movimientos')),
          );
          return;
        }
        final ok = await confirmarLimpiar(
          context,
          nombre: p.nombre,
          cantidad: r.movimientos,
        );
        if (!ok) return;
        await ctrl.limpiarMovimientos(p.id!);

      case PersonaMenu.eliminar:
        final ok = await confirmarEliminar(context, p.nombre);
        if (!ok) return;
        await ctrl.deletePersona(p.id!);
    }
  }
}

class _Filtros extends StatelessWidget {
  final FiltroPersonas actual;
  final ValueChanged<FiltroPersonas> onChanged;

  const _Filtros({required this.actual, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const etiquetas = {
      FiltroPersonas.todos: 'Todos',
      FiltroPersonas.conDeuda: 'Con deuda',
      FiltroPersonas.alDia: 'Al día',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          for (final f in FiltroPersonas.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(etiquetas[f]!),
                selected: actual == f,
                onSelected: (_) => onChanged(f),
              ),
            ),
        ],
      ),
    );
  }
}

class _Saldo extends StatelessWidget {
  final PersonaResumen resumen;
  final bool isDark;

  const _Saldo({required this.resumen, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.outline;
    final verde = isDark ? Colors.green.shade300 : Colors.green.shade700;
    final deuda = isDark ? Colors.amber.shade300 : Colors.orange.shade900;

    if (resumen.conDeuda) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '\$${formatoMonto.format(resumen.saldo.abs())}',
            style: TextStyle(fontWeight: FontWeight.bold, color: deuda),
          ),
          Text('debe', style: TextStyle(fontSize: 11, color: muted)),
        ],
      );
    }

    if (resumen.aFavor) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '\$${formatoMonto.format(resumen.saldo)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: verde),
          ),
          Text('a favor', style: TextStyle(fontSize: 11, color: muted)),
        ],
      );
    }

    return Text(
      'Al día',
      style: TextStyle(fontWeight: FontWeight.bold, color: verde),
    );
  }
}
