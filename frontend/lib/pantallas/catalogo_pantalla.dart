import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado/catalogo_estado.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../ui/cabecera.dart';
import '../ui/tema.dart';
import '../widgets/comunes.dart';
import 'servicio_pantalla.dart';

/// Inicio: saludo, buscador, banner, servicios populares y el catálogo completo con filtros.
class CatalogoPantalla extends StatefulWidget {
  const CatalogoPantalla({super.key});

  @override
  State<CatalogoPantalla> createState() => _CatalogoPantallaState();
}

class _CatalogoPantallaState extends State<CatalogoPantalla> {
  /// Proveedores conocidos que se destacan primero en "Populares" (si existen en el catálogo).
  static const _preferidos = ['telcel', 'cfe', 'at-t', 'movistar', 'netflix', 'spotify', 'izzi', 'totalplay', 'bait'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CatalogoEstado>().cargar());
  }

  String get _saludo {
    final hora = DateTime.now().hour;
    return hora < 12 ? 'Buenos días' : (hora < 19 ? 'Buenas tardes' : 'Buenas noches');
  }

  List<Servicio> _populares(List<Servicio> todos) {
    final elegidos = <Servicio>[];
    for (final clave in _preferidos) {
      final encontrado = todos.where((s) => s.nombre.toLowerCase().contains(clave)).firstOrNull;
      if (encontrado != null && !elegidos.contains(encontrado)) elegidos.add(encontrado);
    }
    if (elegidos.length < 6) {
      final resto = todos.where((s) => !elegidos.contains(s)).toList()
        ..sort((a, b) => b.productos.length.compareTo(a.productos.length));
      elegidos.addAll(resto.take(6 - elegidos.length));
    }
    return elegidos.take(8).toList();
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<CatalogoEstado>();
    final sesion = context.read<SesionEstado>().sesion;
    final nombre = sesion == null || sesion.nombre.isEmpty ? '' : sesion.nombre.split(' ').first;

    return FondoApp(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(nombre.isEmpty ? _saludo : '$_saludo, $nombre',
                          style: const TextStyle(color: Tema.oscuro2, fontSize: 14)),
                      const Text('¿Qué vas a pagar hoy?',
                          style: TextStyle(color: Tema.oscuro, fontSize: 24, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Tema.oscuro,
                    child: Text(nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Container(
                  decoration: Tema.decoracionTarjeta(radio: 14),
                  child: TextField(
                    onChanged: estado.buscar,
                    decoration: const InputDecoration(
                      hintText: 'Buscar servicio (CFE, Telcel, Netflix...)',
                      prefixIcon: Icon(Icons.search),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
              ),
              Expanded(child: _contenido(estado)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _contenido(CatalogoEstado estado) {
    if (estado.cargando && estado.vacio) {
      return const Center(child: CircularProgressIndicator(color: Tema.oscuro));
    }
    if (estado.error != null && estado.vacio) {
      return VistaError(error: estado.error!, alReintentar: () => estado.cargar(forzar: true));
    }
    final servicios = estado.visibles;
    final filtrando = estado.busqueda.trim().isNotEmpty || estado.categoria != null;
    final populares = filtrando ? const <Servicio>[] : _populares(estado.todos);

    return RefreshIndicator(
      color: Tema.oscuro,
      onRefresh: () => estado.cargar(forzar: true),
      child: CustomScrollView(slivers: [
        if (!filtrando) ...[
          const SliverToBoxAdapter(
              child: Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 0), child: _Banner())),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: const TituloSeccion('Populares'),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: populares.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => SizedBox(width: 148, child: _TarjetaServicio(populares[i])),
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
            child: TituloSeccion(filtrando ? 'Resultados (${servicios.length})' : 'Todos los servicios'),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                _Filtro('Todos', estado.categoria == null, () => estado.elegirCategoria(null)),
                for (final c in estado.categorias)
                  _Filtro(c, estado.categoria == c, () => estado.elegirCategoria(c)),
              ],
            ),
          ),
        ),
        if (servicios.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text('No hay servicios que coincidan con tu búsqueda')),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 190,
                mainAxisExtent: 168,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: servicios.length,
              itemBuilder: (_, i) => _TarjetaServicio(servicios[i]),
            ),
          ),
      ]),
    );
  }
}

/// Banner del inicio.
class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 14, 18),
      decoration: BoxDecoration(gradient: Tema.degradadoRosa, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Paga sin filas',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text('Recargas, luz, agua e internet en un solo lugar, desde tu celular o la web.',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 34),
        ),
      ]),
    );
  }
}

class _Filtro extends StatelessWidget {
  const _Filtro(this.texto, this.seleccionado, this.alTocar);
  final String texto;
  final bool seleccionado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FilterChip(
          label: Text(texto),
          selected: seleccionado,
          onSelected: (_) => alTocar(),
          showCheckmark: false,
          backgroundColor: Tema.tarjeta,
          selectedColor: Tema.oscuro,
          labelStyle: TextStyle(
              color: seleccionado ? Colors.white : Tema.oscuro,
              fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal),
        ),
      );
}

/// Tarjeta de un proveedor: logo, nombre, categoría y botón "+" circular.
class _TarjetaServicio extends StatelessWidget {
  const _TarjetaServicio(this.servicio);
  final Servicio servicio;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      alTocar: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServicioPantalla(servicio: servicio))),
      child: Column(children: [
        LogoServicio(idServicio: servicio.idServicio, nombre: servicio.nombre, tamano: 58),
        const SizedBox(height: 8),
        Text(servicio.nombre,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: estilo.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: Tema.oscuro)),
        const Spacer(),
        Row(children: [
          Expanded(
            child: Text(servicio.categoria,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: estilo.labelSmall?.copyWith(color: Tema.oscuro2)),
          ),
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(color: Tema.oscuro, shape: BoxShape.circle),
            child: const Icon(Icons.add, color: Colors.white, size: 18),
          ),
        ]),
      ]),
    );
  }
}
