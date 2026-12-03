import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../core/validaciones.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../ui/cabecera.dart';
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
  bool _cargandoNac = true;
  String? _errorNac;
  bool _ocultar = true;

  /// Id del cliente ya creado en el paso 1 del alta. Si el paso 2 (usuario y contraseña) falla, se reintenta
  /// solo ese paso: así no sale "CURP ya registrada" y la persona no queda atascada.
  int? _idCliente;

  static const _estadosCiviles = ['Soltero(a)', 'Casado(a)', 'Divorciado(a)', 'Viudo(a)', 'Unión libre'];
  static final _soloLetras = FilteringTextInputFormatter.allow(RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ' ]"));

  TextEditingController c(String campo) => _c.putIfAbsent(campo, TextEditingController.new);

  @override
  void initState() {
    super.initState();
    _cargarNacionalidades();
  }

  Future<void> _cargarNacionalidades() async {
    setState(() {
      _cargandoNac = true;
      _errorNac = null;
    });
    try {
      final lista = await context.read<SesionEstado>().auth.nacionalidades();
      if (!mounted) return;
      setState(() {
        _nacionalidades = lista;
        _nacionalidad = lista.where((n) => n.nombre == 'Mexicana').firstOrNull ?? lista.firstOrNull;
        _cargandoNac = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargandoNac = false;
        _errorNac = 'No se pudieron cargar las nacionalidades. Revisa tu internet y toca "Reintentar".';
      });
    }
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
      final auth = context.read<SesionEstado>().auth;
      _idCliente ??= await auth.crearCliente(_cliente());
      await auth.crearAcceso(_idCliente!, c('usuario').text, c('contrasena').text);
      if (mounted) Navigator.pop(context, c('usuario').text.trim());
    } on ApiExcepcion catch (e) {
      if (mounted) {
        // Se detiene el círculo de carga del botón antes de mostrar el aviso
        setState(() => _enviando = false);
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Revisa tus datos'),
            content: SingleChildScrollView(
              child: Text(_idCliente == null
                  ? e.detalle
                  : '${e.detalle}\n\nTus datos personales ya se guardaron. '
                      'Corrige el usuario o la contraseña y vuelve a presionar "Crear cuenta".'),
            ),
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
      appBar: appBarOscura('Crear cuenta'),
      body: FondoApp(
        child: ContenidoCentrado(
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
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(children: [
                  _campo('nombre', 'Nombre', formato: [_soloLetras], validar: (v) => Validaciones.nombre(v, 'El nombre')),
                  _campo('segundoNombre', 'Segundo nombre (opcional)', formato: [_soloLetras], validar: (v) => Validaciones.nombre(v, 'El segundo nombre', obligatorio: false)),
                  _campo('apellidoPaterno', 'Apellido paterno', formato: [_soloLetras], validar: (v) => Validaciones.nombre(v, 'El apellido paterno')),
                  _campo('apellidoMaterno', 'Apellido materno', formato: [_soloLetras], validar: (v) => Validaciones.nombre(v, 'El apellido materno')),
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
                  if (_cargandoNac)
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                      title: Text('Cargando nacionalidades...'),
                    )
                  else if (_errorNac != null)
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_errorNac!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _cargarNacionalidades,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ])
                  else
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
                      validar: (v) =>
                          Validaciones.curpValida(v) ??
                          Validaciones.curpCoherente(v,
                              paterno: c('apellidoPaterno').text,
                              materno: c('apellidoMaterno').text,
                              nombre: c('nombre').text,
                              fecha: _nacimiento,
                              sexo: _sexo)),
                  _campo('rfc', 'RFC con homoclave',
                      formato: [...mayusculas, LengthLimitingTextInputFormatter(13)],
                      mayusculas: TextCapitalization.characters,
                      validar: (v) =>
                          Validaciones.rfcValido(v) ??
                          Validaciones.rfcCoherente(v,
                              paterno: c('apellidoPaterno').text,
                              materno: c('apellidoMaterno').text,
                              nombre: c('nombre').text,
                              fecha: _nacimiento,
                              curp: c('curp').text)),
                ]),
              ),
            ),
            Step(
              title: const Text('Contacto y domicilio'),
              isActive: _paso >= 1,
              content: Form(
                key: _formularios[1],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(children: [
                  _campo('correo', 'Correo electrónico',
                      teclado: TextInputType.emailAddress,
                      mayusculas: TextCapitalization.none,
                      validar: Validaciones.correoValido),
                  _campo('telefono', 'Teléfono celular (10 dígitos)',
                      teclado: TextInputType.phone,
                      formato: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                      validar: (v) => Validaciones.telefono(v)),
                  _campo('calle', 'Calle', validar: Validaciones.calleValida),
                  Row(children: [
                    Expanded(child: _campo('numeroExterior', 'Núm. exterior', validar: Validaciones.numeroExterior)),
                    const SizedBox(width: 12),
                    Expanded(child: _campo('numeroInterior', 'Núm. interior', validar: Validaciones.numeroInterior)),
                  ]),
                  _campo('colonia', 'Colonia', validar: Validaciones.coloniaValida),
                  _campo('municipio', 'Municipio o alcaldía', validar: (v) => Validaciones.municipioEstado(v, 'El municipio')),
                  Row(children: [
                    Expanded(child: _campo('estado', 'Estado', validar: (v) => Validaciones.municipioEstado(v, 'El estado'))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _campo('cp', 'Código postal',
                          teclado: TextInputType.number,
                          formato: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                          validar: Validaciones.cp),
                    ),
                  ]),
                  _campo('ocupacion', 'Ocupación', formato: [_soloLetras], validar: Validaciones.ocupacion),
                  _campo('empresa', 'Empresa o escuela', validar: Validaciones.empresaValida),
                  _campo('ingreso', 'Ingreso mensual',
                      teclado: const TextInputType.numberWithOptions(decimal: true),
                      formato: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))],
                      validar: Validaciones.ingreso),
                ]),
              ),
            ),
            Step(
              title: const Text('Acceso'),
              isActive: _paso >= 2,
              content: Form(
                key: _formularios[2],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: () => setState(() {}),
                child: Column(children: [
                  _campo('usuario', 'Usuario',
                      mayusculas: TextCapitalization.none,
                      ayuda: 'De 4 a 50 caracteres: letras, números y . _ -',
                      formato: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._-]'))],
                      validar: Validaciones.usuarioValido),
                  _campo('contrasena', 'Contraseña',
                      oculto: _ocultar,
                      mayusculas: TextCapitalization.none,
                      ayuda: 'Mínimo 8 caracteres con mayúscula, minúscula, número y símbolo',
                      sufijo: IconButton(
                        icon: Icon(_ocultar ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _ocultar = !_ocultar),
                      ),
                      validar: (v) => Validaciones.contrasena(v, usuario: c('usuario').text)),
                  _Requisitos(Validaciones.requisitosContrasena(c('contrasena').text, usuario: c('usuario').text)),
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
      ),
    );
  }
}

/// Requisitos de la contraseña que se van marcando mientras se escribe.
class _Requisitos extends StatelessWidget {
  const _Requisitos(this.items);
  final List<({String texto, bool cumple})> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in items)
            Row(children: [
              Icon(r.cumple ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 16, color: r.cumple ? Colors.green.shade700 : Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(r.texto,
                    style: TextStyle(fontSize: 12, color: r.cumple ? Colors.green.shade800 : Colors.black54)),
              ),
            ]),
        ],
      ),
    );
  }
}

class _Mayusculas extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue anterior, TextEditingValue nuevo) =>
      nuevo.copyWith(text: nuevo.text.toUpperCase());
}
