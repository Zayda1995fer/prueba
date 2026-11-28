import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../ui/ondas.dart';
import '../widgets/comunes.dart';

/// Alta de cliente en 3 pasos. El mismo usuario sirve para la web y para el celular.
class RegistroPantalla extends StatefulWidget {
  const RegistroPantalla({super.key});

  @override
  State<RegistroPantalla> createState() => _RegistroPantallaState();
}

class _RegistroPantallaState extends State<RegistroPantalla> {
  final _formularios = List.generate(3, (_) => GlobalKey<FormState>());
  final _c = <String, TextEditingController>{};
  int _paso = 0;
  bool _enviando = false;
  DateTime? _nacimiento;
  String _sexo = 'H';
  String _estadoCivil = 'Soltero(a)';
  Nacionalidad? _nacionalidad;
  List<Nacionalidad> _nacionalidades = [];
  bool _ocultar = true;

  static const _estadosCiviles = ['Soltero(a)', 'Casado(a)', 'Divorciado(a)', 'Viudo(a)', 'Unión libre'];
  static final _soloLetras = FilteringTextInputFormatter.allow(RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ' ]"));

  TextEditingController c(String campo) => _c.putIfAbsent(campo, TextEditingController.new);

  @override
  void initState() {
    super.initState();
    context.read<SesionEstado>().auth.nacionalidades().then((lista) {
      if (!mounted) return;
      setState(() {
        _nacionalidades = lista;
        _nacionalidad = lista.where((n) => n.nombre == 'Mexicana').firstOrNull ?? lista.firstOrNull;
      });
    }).catchError((_) {});
  }

  @override
  void dispose() {
    for (final controlador in _c.values) {
      controlador.dispose();
    }
    super.dispose();
  }

  String? _requerido(String? v, {int minimo = 2}) =>
      (v == null || v.trim().length < minimo) ? 'Campo obligatorio (mínimo $minimo caracteres)' : null;

  Map<String, dynamic> _cliente() {
    String? opcional(String campo) => c(campo).text.trim().isEmpty ? null : c(campo).text.trim();
    final f = _nacimiento!;
    return {
      'nombre': c('nombre').text.trim(),
      if (opcional('segundoNombre') != null) 'segundoNombre': opcional('segundoNombre'),
      'apellidoPaterno': c('apellidoPaterno').text.trim(),
      'apellidoMaterno': c('apellidoMaterno').text.trim(),
      'fechaNacimiento':
          '${f.year.toString().padLeft(4, '0')}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}',
      'curp': c('curp').text.trim().toUpperCase(),
      'rfc': c('rfc').text.trim().toUpperCase(),
      'sexo': _sexo,
      'nacionalidad': [
        {'id': _nacionalidad!.id, 'nombre': _nacionalidad!.nombre}
      ],
      'estadoCivil': _estadoCivil,
      'correoElectronico': c('correo').text.trim().toLowerCase(),
      'telefonoMovil': int.parse(c('telefono').text.trim()),
      'domicilio': {
        'calle': c('calle').text.trim(),
        'numeroExterior': c('numeroExterior').text.trim(),
        if (opcional('numeroInterior') != null) 'numeroInterior': opcional('numeroInterior'),
        'colonia': c('colonia').text.trim(),
        'municipio': c('municipio').text.trim(),
        'estado': c('estado').text.trim(),
        'codigoPostal': c('cp').text.trim(),
        'pais': 'México',
      },
      'ocupacion': c('ocupacion').text.trim(),
      'empresa': c('empresa').text.trim(),
      'ingresoMensual': double.parse(c('ingreso').text.trim()),
    };
  }

  Future<void> _siguiente() async {
    if (!_formularios[_paso].currentState!.validate()) return;
    if (_paso == 0 && (_nacimiento == null || _nacionalidad == null)) {
      mostrarMensaje(context, 'Elige tu fecha de nacimiento y nacionalidad', error: true);
      return;
    }
    if (_paso < 2) {
      setState(() => _paso++);
      return;
    }
    setState(() => _enviando = true);
    try {
      await context.read<SesionEstado>().auth.registrar(_cliente(), c('usuario').text, c('contrasena').text);
      if (mounted) Navigator.pop(context, c('usuario').text.trim());
    } on ApiExcepcion catch (e) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Revisa tus datos'),
            content: SingleChildScrollView(child: Text(e.detalle)),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido'))],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Widget _campo(String campo, String etiqueta,
      {String? Function(String?)? validar,
      TextInputType? teclado,
      List<TextInputFormatter>? formato,
      TextCapitalization mayusculas = TextCapitalization.words,
      bool oculto = false,
      Widget? sufijo,
      String? ayuda}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c(campo),
        keyboardType: teclado,
        inputFormatters: formato,
        textCapitalization: mayusculas,
        obscureText: oculto,
        decoration: InputDecoration(labelText: etiqueta, helperText: ayuda, suffixIcon: sufijo),
        validator: validar ?? _requerido,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mayusculas = [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), _Mayusculas()];
    return Scaffold(
      appBar: appBarMorada('Crear cuenta'),
      body: ContenidoCentrado(
        child: Stepper(
          currentStep: _paso,
          onStepContinue: _enviando ? null : _siguiente,
          onStepCancel: _paso == 0 ? null : () => setState(() => _paso--),
          onStepTapped: (i) => i < _paso ? setState(() => _paso = i) : null,
          controlsBuilder: (context, d) => Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(children: [
              FilledButton(
                onPressed: d.onStepContinue,
                child: _enviando
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_paso == 2 ? 'Crear cuenta' : 'Siguiente'),
              ),
              const SizedBox(width: 8),
              if (_paso > 0) TextButton(onPressed: d.onStepCancel, child: const Text('Atrás')),
            ]),
          ),
          steps: [
            Step(
              title: const Text('Datos personales'),
              isActive: _paso >= 0,
              content: Form(
                key: _formularios[0],
                child: Column(children: [
                  _campo('nombre', 'Nombre', formato: [_soloLetras]),
                  _campo('segundoNombre', 'Segundo nombre (opcional)', formato: [_soloLetras], validar: (_) => null),
                  _campo('apellidoPaterno', 'Apellido paterno', formato: [_soloLetras]),
                  _campo('apellidoMaterno', 'Apellido materno', formato: [_soloLetras]),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.cake_outlined),
                    title: Text(_nacimiento == null
                        ? 'Fecha de nacimiento'
                        : '${_nacimiento!.day}/${_nacimiento!.month}/${_nacimiento!.year}'),
                    trailing: const Icon(Icons.edit_calendar),
                    onTap: () async {
                      final hoy = DateTime.now();
                      final fecha = await showDatePicker(
                        context: context,
                        initialDate: _nacimiento ?? DateTime(hoy.year - 20),
                        firstDate: DateTime(hoy.year - 100),
                        lastDate: DateTime(hoy.year - 18, hoy.month, hoy.day),
                        helpText: 'Debes ser mayor de edad',
                      );
                      if (fecha != null) setState(() => _nacimiento = fecha);
                    },
                  ),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sexo,
                        decoration: const InputDecoration(labelText: 'Sexo'),
                        items: const [
                          DropdownMenuItem(value: 'H', child: Text('Hombre')),
                          DropdownMenuItem(value: 'M', child: Text('Mujer')),
                        ],
                        onChanged: (v) => setState(() => _sexo = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _estadoCivil,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Estado civil'),
                        items: [for (final e in _estadosCiviles) DropdownMenuItem(value: e, child: Text(e))],
                        onChanged: (v) => setState(() => _estadoCivil = v!),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Nacionalidad>(
                    initialValue: _nacionalidad,
                    decoration: const InputDecoration(labelText: 'Nacionalidad'),
                    items: [for (final n in _nacionalidades) DropdownMenuItem(value: n, child: Text(n.nombre))],
                    onChanged: (v) => setState(() => _nacionalidad = v),
                  ),
                  const SizedBox(height: 12),
                  _campo('curp', 'CURP',
                      formato: [...mayusculas, LengthLimitingTextInputFormatter(18)],
                      mayusculas: TextCapitalization.characters,
                      validar: (v) => (v ?? '').trim().length == 18 ? null : 'La CURP tiene 18 caracteres'),
                  _campo('rfc', 'RFC con homoclave',
                      formato: [...mayusculas, LengthLimitingTextInputFormatter(13)],
                      mayusculas: TextCapitalization.characters,
                      validar: (v) => (v ?? '').trim().length == 13 ? null : 'El RFC de persona física tiene 13 caracteres'),
                ]),
              ),
            ),
            Step(
              title: const Text('Contacto y domicilio'),
              isActive: _paso >= 1,
              content: Form(
                key: _formularios[1],
                child: Column(children: [
                  _campo('correo', 'Correo electrónico',
                      teclado: TextInputType.emailAddress,
                      mayusculas: TextCapitalization.none,
                      validar: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$').hasMatch((v ?? '').trim())
                          ? null
                          : 'Correo no válido'),
                  _campo('telefono', 'Teléfono celular (10 dígitos)',
                      teclado: TextInputType.phone,
                      formato: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                      validar: (v) => (v ?? '').length == 10 ? null : 'Deben ser 10 dígitos'),
                  _campo('calle', 'Calle'),
                  Row(children: [
                    Expanded(child: _campo('numeroExterior', 'Núm. exterior', validar: (v) => _requerido(v, minimo: 1))),
                    const SizedBox(width: 12),
                    Expanded(child: _campo('numeroInterior', 'Núm. interior', validar: (_) => null)),
                  ]),
                  _campo('colonia', 'Colonia'),
                  _campo('municipio', 'Municipio o alcaldía'),
                  Row(children: [
                    Expanded(child: _campo('estado', 'Estado')),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _campo('cp', 'Código postal',
                          teclado: TextInputType.number,
                          formato: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                          validar: (v) => (v ?? '').length == 5 ? null : '5 dígitos'),
                    ),
                  ]),
                  _campo('ocupacion', 'Ocupación', formato: [_soloLetras], validar: (v) => _requerido(v, minimo: 3)),
                  _campo('empresa', 'Empresa o escuela'),
                  _campo('ingreso', 'Ingreso mensual',
                      teclado: const TextInputType.numberWithOptions(decimal: true),
                      formato: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))],
                      validar: (v) => (double.tryParse(v ?? '') ?? 0) > 0 ? null : 'Escribe un monto mayor a cero'),
                ]),
              ),
            ),
            Step(
              title: const Text('Acceso'),
              isActive: _paso >= 2,
              content: Form(
                key: _formularios[2],
                child: Column(children: [
                  _campo('usuario', 'Usuario',
                      mayusculas: TextCapitalization.none,
                      ayuda: 'De 4 a 50 caracteres: letras, números y . _ -',
                      formato: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._-]'))],
                      validar: (v) => (v ?? '').length >= 4 ? null : 'Mínimo 4 caracteres'),
                  _campo('contrasena', 'Contraseña',
                      oculto: _ocultar,
                      mayusculas: TextCapitalization.none,
                      ayuda: 'Mínimo 8 caracteres con mayúscula, minúscula, número y símbolo',
                      sufijo: IconButton(
                        icon: Icon(_ocultar ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _ocultar = !_ocultar),
                      ),
                      validar: (v) {
                        final t = v ?? '';
                        final segura = t.length >= 8 &&
                            RegExp('[A-Z]').hasMatch(t) &&
                            RegExp('[a-z]').hasMatch(t) &&
                            RegExp('[0-9]').hasMatch(t) &&
                            RegExp(r'[^A-Za-z0-9]').hasMatch(t);
                        return segura ? null : 'La contraseña no cumple los requisitos';
                      }),
                  _campo('confirmar', 'Confirma la contraseña',
                      oculto: _ocultar,
                      mayusculas: TextCapitalization.none,
                      validar: (v) => v == c('contrasena').text ? null : 'Las contraseñas no coinciden'),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Mayusculas extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue anterior, TextEditingValue nuevo) =>
      nuevo.copyWith(text: nuevo.text.toUpperCase());
}
