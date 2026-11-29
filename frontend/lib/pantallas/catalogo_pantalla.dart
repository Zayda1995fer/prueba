import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado/catalogo_estado.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../ui/ondas.dart';
import '../ui/tema.dart';
import '../widgets/comunes.dart';
import 'servicio_pantalla.dart';

/// Catálogo de proveedores de GestoPago con búsqueda y filtro por categoría.
class CatalogoPantalla extends StatefulWidget {
  const CatalogoPantalla({super.key});

  @override
  State<CatalogoPantalla> createState() => _CatalogoPantallaState();
}

class _CatalogoPantallaState extends State<CatalogoPantalla> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CatalogoEstado>().cargar());
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<CatalogoEstado>();
    final sesion = context.read<SesionEstado>().sesion;
    final nombre = sesion == null || sesion.nombre.isEmpty ? '' : sesion.nombre.split(' ').first;
    final ancho = MediaQuery.sizeOf(context).width >= 800;

    return Stack(children: [
      const FondoOndas(altura: 220),
      SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
                    style: const TextStyle(color: Colors.white70, fontSize: 14)),
                const Text('¿Qué vas a pagar hoy?',
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
              if (!ancho)
                const CircleAvatar(
                    backgroundColor: Colors.white24, child: Icon(Icons.bolt_rounded, color: Colors.white)),
            ]),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: Tema.sombra),
              child: TextField(
                onChanged: estado.buscar,
                decoration: const InputDecoration(
                  hintText: 'Buscar (CFE, Telcel, Netflix...)',
                  prefixIcon: Icon(Icons.search, color: Tema.morado),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _contenido(estado)),
        ]),
      ),
    ]);
  }

  Widget _contenido(CatalogoEstado estado) {
    if (estado.cargando && estado.vacio) {
      return const Center(child: CircularProgressIndicator());
    }
    if (estado.error != null && estado.vacio) {
      return VistaError(error: estado.error!, alReintentar: () => estado.cargar(forzar: true));
    }
    final servicios = estado.visibles;
    return RefreshIndicator(
      onRefresh: () => estado.cargar(forzar: true),
      child: CustomScrollView(slivers: [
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
                maxCrossAxisExtent: 200,
                mainAxisExtent: 172,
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
          backgroundColor: Colors.white,
          selectedColor: Tema.morado,
          labelStyle: TextStyle(
              color: seleccionado ? Colors.white : Tema.moradoOscuro,
              fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal),
        ),
      );
}

class _TarjetaServicio extends StatelessWidget {
  const _TarjetaServicio(this.servicio);
  final Servicio servicio;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: Tema.sombra),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServicioPantalla(servicio: servicio))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            LogoServicio(idServicio: servicio.idServicio, nombre: servicio.nombre, tamano: 60),
            const SizedBox(height: 10),
            Text(servicio.nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: estilo.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                  color: Tema.morado.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
              child: Text(servicio.categoria,
                  style: estilo.labelSmall?.copyWith(color: Tema.moradoOscuro, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }
}
