import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../core/formato.dart';
import '../core/validaciones.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';
import '../ui/cabecera.dart';
import '../ui/tema.dart';
import '../widgets/comunes.dart';
import 'confirmar_pantalla.dart';

/// Elegir producto, capturar y VALIDAR la referencia (o teléfono) antes de poder continuar.
class ServicioPantalla extends StatefulWidget {
  const ServicioPantalla({super.key, required this.servicio});
  final Servicio servicio;

  @override
  State<ServicioPantalla> createState() => _ServicioPantallaState();
}

class _ServicioPantallaState extends State<ServicioPantalla> {
  final _formulario = GlobalKey<FormState>();
  final _destino = TextEditingController();
  final _monto = TextEditingController();
  late Producto _producto;
  bool _validando = false;
  ValidacionReferencia? _validacion;
  String? _destinoValidado;
  String? _error;

  @override
  void initState() {
    super.initState();
    _producto = widget.servicio.productos.first;
    _destino.addListener(() {
      // Si cambia la referencia después de validarla, hay que validarla otra vez
      if (_destinoValidado != null && _destino.text.trim() != _destinoValidado) {
        setState(() {
          _validacion = null;
          _destinoValidado = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _destino.dispose();
    _monto.dispose();
    super.dispose();
  }

  bool get _montoLibre => _producto.montoFijo == null;
  bool get _pideDestino => _producto.tipoDestino != TipoDestino.ninguno;
  bool get _listo => !_pideDestino || (_validacion?.valida == true && _destinoValidado == _destino.text.trim());

  void _elegir(Producto p) => setState(() {
        _producto = p;
        _validacion = null;
        _destinoValidado = null;
        _error = null;
      });

  String? _validarDestino(String? v) {
    if (_producto.tipoDestino == TipoDestino.telefono) {
      return Validaciones.telefono(v, etiqueta: 'El teléfono');
    }
    return Validaciones.referenciaValida(v);
  }

  String? _validarMonto(String? v) {
    if (!_montoLibre) return null;
    final monto = double.tryParse((v ?? '').trim());
    if (monto == null || monto <= 0) return 'Escribe el monto a pagar';
    if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch((v ?? '').trim())) return 'Máximo 2 decimales';
    if (monto < _producto.montoMinimo || monto > _producto.montoMaximo) {
      return 'El monto debe estar entre ${Formato.moneda(_producto.montoMinimo)} y ${Formato.moneda(_producto.montoMaximo)}';
    }
    return null;
  }

  Future<void> _validar() async {
    if (!_formulario.currentState!.validate()) return;
    final destino = _destino.text.trim();
    setState(() {
      _validando = true;
      _error = null;
    });
    try {
      final api = context.read<SesionEstado>().api;
      final r = await PagosServicio(api).validarReferencia(_producto, destino);
      setState(() {
        _validacion = r;
        _destinoValidado = r.valida ? destino : null;
        // El proveedor informa el adeudo: se sugiere como monto a pagar
        if (r.valida && _montoLibre && (r.saldoPendiente ?? 0) > 0 && _monto.text.isEmpty) {
          _monto.text = r.saldoPendiente!.toStringAsFixed(2);
        }
      });
    } on ApiExcepcion catch (e) {
      setState(() => _error = e.detalle);
    } finally {
      if (mounted) setState(() => _validando = false);
    }
  }

  void _continuar() {
    if (!_formulario.currentState!.validate() || !_listo) return;
    final monto = _producto.montoFijo ?? double.parse(_monto.text.trim());
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmarPantalla(
          servicio: widget.servicio,
          producto: _producto,
          monto: monto,
          destino: _pideDestino ? _destino.text.trim() : null,
          validacion: _validacion,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.servicio;
    final estilo = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: appBarOscura(s.nombre),
      body: FondoApp(
        child: ContenidoCentrado(
        child: Form(
          key: _formulario,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Tarjeta(
              child: Row(children: [
              LogoServicio(idServicio: s.idServicio, nombre: s.nombre, tamano: 72),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.nombre, style: estilo.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Tema.oscuro)),
                  Text(s.categoria, style: estilo.bodyMedium?.copyWith(color: Colors.black54)),
                  if (s.verificaReferencia)
                    Text('La referencia se verifica con el proveedor',
                        style: estilo.bodySmall?.copyWith(color: Tema.morado)),
                ]),
              ),
            ]),
            ),
            const SizedBox(height: 20),
            Text('1. Elige el producto', style: estilo.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Tema.oscuro)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in s.productos)
                ChoiceChip(
                  label: Text(p.montoFijo != null ? '${p.nombre} · ${Formato.moneda(p.montoFijo)}' : p.nombre),
                  selected: p.idProducto == _producto.idProducto,
                  showCheckmark: false,
                  selectedColor: Tema.oscuro,
                  labelStyle: TextStyle(
                      color: p.idProducto == _producto.idProducto ? Colors.white : Tema.oscuro,
                      fontWeight: p.idProducto == _producto.idProducto ? FontWeight.bold : FontWeight.normal),
                  onSelected: (_) => _elegir(p),
                ),
            ]),
            if ((_producto.leyenda ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.info_outline, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_producto.leyenda!, style: estilo.bodySmall)),
                  ]),
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (_pideDestino) ...[
              Text(_producto.tipoDestino == TipoDestino.telefono ? '2. Número a recargar' : '2. Referencia de pago',
                  style: estilo.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Tema.oscuro)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _destino,
                keyboardType:
                    _producto.tipoDestino == TipoDestino.telefono ? TextInputType.phone : TextInputType.text,
                inputFormatters: _producto.tipoDestino == TipoDestino.telefono
                    ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)]
                    : [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), LengthLimitingTextInputFormatter(45)],
                decoration: InputDecoration(
                  labelText: _producto.tipoDestino == TipoDestino.telefono ? 'Teléfono (10 dígitos)' : 'Referencia',
                  helperText: _producto.tipoDestino == TipoDestino.referencia ? 'Viene impresa en tu recibo' : null,
                  prefixIcon: Icon(_producto.tipoDestino == TipoDestino.telefono ? Icons.phone_android : Icons.receipt_long),
                ),
                validator: _validarDestino,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _validando ? null : _validar,
                icon: _validando
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.verified_outlined),
                label: Text(_validando ? 'Validando...' : 'Validar'),
              ),
              if (_validacion != null) ...[
                const SizedBox(height: 12),
                _ResultadoValidacion(_validacion!),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: esquema.error)),
              ],
              const SizedBox(height: 20),
            ],
            Text(_pideDestino ? '3. Monto' : '2. Monto', style: estilo.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Tema.oscuro)),
            const SizedBox(height: 8),
            if (_montoLibre)
              TextFormField(
                controller: _monto,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}(\.\d{0,2})?'))],
                decoration: InputDecoration(
                  labelText: 'Monto a pagar',
                  prefixText: r'$ ',
                  helperText: _producto.comision > 0 ? 'Comisión del servicio: ${Formato.moneda(_producto.comision)}' : null,
                ),
                validator: _validarMonto,
              )
            else
              Text(Formato.moneda(_producto.montoFijo), style: estilo.headlineSmall),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _listo ? _continuar : null,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              icon: const Icon(Icons.arrow_forward),
              label: Text(_listo ? 'Continuar' : 'Valida la referencia para continuar'),
            ),
          ]),
        ),
        ),
      ),
    );
  }
}

class _ResultadoValidacion extends StatelessWidget {
  const _ResultadoValidacion(this.v);
  final ValidacionReferencia v;

  @override
  Widget build(BuildContext context) {
    final color = v.valida ? const Color(0xFF146C2E) : Theme.of(context).colorScheme.error;
    return Card(
      color: v.valida ? const Color(0xFFDCF5E3) : const Color(0xFFFDE2E1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(v.valida ? Icons.check_circle : Icons.cancel, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(v.valida ? 'Referencia válida' : 'Referencia no válida',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold)),
              Text(v.mensaje),
              if (v.saldoPendiente != null)
                Text(
                    v.saldoPendiente! > 0
                        ? 'Adeudo informado por el proveedor: ${Formato.moneda(v.saldoPendiente)}'
                        : v.saldoPendiente! == 0
                            ? 'Sin adeudo pendiente'
                            : 'Saldo a favor: ${Formato.moneda(-v.saldoPendiente!)}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              if (!v.valida) const Text('Corrige la referencia: no se puede pagar con una referencia inválida.'),
            ]),
          ),
        ]),
      ),
    );
  }
}
