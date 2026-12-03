import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../core/api_excepcion.dart';
import '../core/formato.dart';
import '../core/validaciones.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';
import '../ui/cabecera.dart';
import '../widgets/comunes.dart';
import 'resultado_pantalla.dart';

/// Resumen de la operación, código de verificación y confirmación explícita del usuario.
class ConfirmarPantalla extends StatefulWidget {
  const ConfirmarPantalla({
    super.key,
    required this.servicio,
    required this.producto,
    required this.monto,
    required this.destino,
    this.validacion,
  });

  final Servicio servicio;
  final Producto producto;
  final double monto;
  final String? destino;
  final ValidacionReferencia? validacion;

  @override
  State<ConfirmarPantalla> createState() => _ConfirmarPantallaState();
}

class _ConfirmarPantallaState extends State<ConfirmarPantalla> {
  /// Llave de idempotencia: la misma para todos los reintentos de ESTE pago (nunca se cobra dos veces).
  final String _idSolicitud = const Uuid().v4();
  final _codigo = TextEditingController();
  late final PagosServicio _pagos;
  List<Cuenta> _cuentas = [];
  Cuenta? _cuenta;
  ApiExcepcion? _errorCuentas;
  bool _cargando = true;
  bool _pidiendoCodigo = false;
  bool _pagando = false;
  bool _confirmo = false;
  String? _avisoCodigo;

  @override
  void initState() {
    super.initState();
    _pagos = PagosServicio(context.read<SesionEstado>().api);
    _cargarCuentas();
  }

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _cargarCuentas() async {
    setState(() {
      _cargando = true;
      _errorCuentas = null;
    });
    try {
      final cuentas = await CuentasServicio(context.read<SesionEstado>().api).activas();
      setState(() {
        _cuentas = cuentas;
        _cuenta = cuentas.isEmpty ? null : cuentas.first;
      });
    } on ApiExcepcion catch (e) {
      setState(() => _errorCuentas = e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _pedirCodigo() async {
    final sesion = context.read<SesionEstado>().sesion!;
    setState(() => _pidiendoCodigo = true);
    try {
      final r = await _pagos.solicitarCodigo(sesion.idCliente, _cuenta!.numeroCuenta);
      setState(() {
        if (r.codigo != null) {
          // Solo en el ambiente de pruebas el backend devuelve el código
          _avisoCodigo = 'Código de prueba: ${r.codigo} (vence en ${r.vigencia} min)';
        } else {
          _avisoCodigo = r.porCorreo
              ? 'Te enviamos el código a tu correo. Vence en ${r.vigencia} minutos.'
              : 'No se pudo enviar el código: el servidor no tiene configurado el correo. Avisa al administrador.';
        }
      });
    } on ApiExcepcion catch (e) {
      if (mounted) mostrarMensaje(context, e.detalle, error: true);
    } finally {
      if (mounted) setState(() => _pidiendoCodigo = false);
    }
  }

  Future<void> _pagar() async {
    final sesion = context.read<SesionEstado>().sesion!;
    setState(() => _pagando = true);
    try {
      final r = await _pagos.pagar(
        idSolicitud: _idSolicitud,
        idCliente: sesion.idCliente,
        numeroCuenta: _cuenta!.numeroCuenta,
        producto: widget.producto,
        monto: widget.monto,
        destino: widget.destino,
        codigo2fa: _codigo.text.trim(),
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => ResultadoPantalla.pago(r.pago, mensaje: r.mensaje)),
        (ruta) => ruta.isFirst,
      );
    } on ApiExcepcion catch (e) {
      if (!mounted) return;
      if (e.pagoRechazado) {
        // El proveedor no aplicó el pago: el backend ya devolvió el saldo
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => ResultadoPantalla.rechazado(
              servicio: widget.servicio.nombre,
              idServicio: widget.servicio.idServicio,
              producto: widget.producto.nombre,
              monto: widget.monto,
              referencia: widget.destino,
              motivo: e.mensaje,
            ),
          ),
          (ruta) => ruta.isFirst,
        );
      } else if (e.tiempoAgotado || e.sinConexion) {
        // No sabemos si llegó: se puede reintentar con la MISMA solicitud sin riesgo de doble cobro
        mostrarMensaje(context, '${e.mensaje} Puedes volver a presionar "Pagar": no se cobrará dos veces.',
            error: true);
      } else {
        mostrarMensaje(context, e.detalle, error: true);
      }
    } finally {
      if (mounted) setState(() => _pagando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    final total = widget.monto;
    final saldoSuficiente = _cuenta != null && _cuenta!.saldo >= total;
    final puedePagar = !_pagando &&
        _confirmo &&
        saldoSuficiente &&
        RegExp(r'^\d{6}$').hasMatch(_codigo.text.trim());

    return PopScope(
      canPop: !_pagando,
      child: Scaffold(
        appBar: appBarOscura('Confirmar pago'),
        body: FondoApp(
          child: ContenidoCentrado(
          child: _cargando
              ? const Center(child: CircularProgressIndicator())
              : _errorCuentas != null
                  ? VistaError(error: _errorCuentas!, alReintentar: _cargarCuentas)
                  : ListView(padding: const EdgeInsets.all(16), children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [
                            Row(children: [
                              LogoServicio(idServicio: widget.servicio.idServicio, nombre: widget.servicio.nombre),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(widget.servicio.nombre, style: estilo.titleMedium),
                                  Text(widget.producto.nombre, style: estilo.bodySmall),
                                ]),
                              ),
                            ]),
                            const Divider(height: 24),
                            if (widget.destino != null)
                              Dato(widget.producto.tipoDestino == TipoDestino.telefono ? 'Teléfono' : 'Referencia',
                                  widget.destino!),
                            if (widget.validacion?.verificadaConProveedor == true)
                              const Dato('Verificación', 'Confirmada por el proveedor'),
                            Dato('Monto', Formato.moneda(widget.monto)),
                            if (widget.producto.comision > 0)
                              Dato('Comisión del servicio', Formato.moneda(widget.producto.comision)),
                            const Divider(height: 24),
                            Dato('Total a cargar a tu cuenta', Formato.moneda(total), resaltar: true),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_cuentas.isEmpty)
                        const Text('No tienes cuentas activas para pagar.')
                      else
                        DropdownButtonFormField<Cuenta>(
                          initialValue: _cuenta,
                          decoration: const InputDecoration(labelText: 'Pagar con la cuenta'),
                          items: [
                            for (final c in _cuentas)
                              DropdownMenuItem(
                                  value: c, child: Text('${c.terminacion} · Saldo ${Formato.moneda(c.saldo)}')),
                          ],
                          onChanged: _pagando ? null : (c) => setState(() => _cuenta = c),
                        ),
                      if (_cuenta != null && !saldoSuficiente)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                              'Saldo insuficiente: tienes ${Formato.moneda(_cuenta!.saldo)} y necesitas ${Formato.moneda(total)}',
                              style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ),
                      const SizedBox(height: 20),
                      Text('Código de verificación', style: estilo.titleMedium),
                      const SizedBox(height: 8),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: TextField(
                            controller: _codigo,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                            decoration: InputDecoration(
                              labelText: 'Código de 6 dígitos',
                              // Aviso en vivo: aparece en cuanto empieza a escribir y se quita al completar 6 dígitos
                              errorText: (_codigo.text.isNotEmpty && !Validaciones.codigo2fa.hasMatch(_codigo.text))
                                  ? 'Faltan ${6 - _codigo.text.length} dígitos del código'
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: OutlinedButton(
                            onPressed: (_pidiendoCodigo || _pagando || _cuenta == null) ? null : _pedirCodigo,
                            child: Text(_avisoCodigo == null ? 'Enviar código' : 'Reenviar'),
                          ),
                        ),
                      ]),
                      if (_avisoCodigo != null)
                        Padding(padding: const EdgeInsets.only(top: 8), child: Text(_avisoCodigo!)),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        value: _confirmo,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text('Revisé los datos y autorizo este pago'),
                        onChanged: _pagando ? null : (v) => setState(() => _confirmo = v ?? false),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: puedePagar ? _pagar : null,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        icon: _pagando
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.lock),
                        label: Text(_pagando ? 'Procesando con el proveedor...' : 'Pagar ${Formato.moneda(total)}'),
                      ),
                      if (_pagando)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text('Esto puede tardar hasta un minuto. No cierres la aplicación.',
                              textAlign: TextAlign.center),
                        ),
                    ]),
          ),
        ),
      ),
    );
  }
}
