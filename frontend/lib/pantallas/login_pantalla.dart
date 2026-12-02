import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../estado/sesion_estado.dart';
import '../ui/cabecera.dart';
import '../ui/tema.dart';
import '../widgets/comunes.dart';
import 'registro_pantalla.dart';

class LoginPantalla extends StatefulWidget {
  const LoginPantalla({super.key});

  @override
  State<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends State<LoginPantalla> {
  final _formulario = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();
  bool _ocultar = true;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _usuario.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await context.read<SesionEstado>().iniciarSesion(_usuario.text, _contrasena.text);
    } on ApiExcepcion catch (e) {
      setState(() => _error = e.detalle);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  /// Campos con solo la línea inferior, como en el diseño de referencia.
  ThemeData _tema(BuildContext context) {
    const linea = UnderlineInputBorder(borderSide: BorderSide(color: Tema.oscuro));
    return Theme.of(context).copyWith(
      inputDecorationTheme: Theme.of(context).inputDecorationTheme.copyWith(
            filled: false,
            border: linea,
            enabledBorder: linea,
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Tema.morado, width: 2)),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aviso = context.watch<SesionEstado>().avisoCierre;
    return Scaffold(
      body: FondoApp(
        child: SingleChildScrollView(
          child: Column(children: [
            FondoDiagonal(
              altura: 300,
              hijo: SafeArea(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: Tema.tarjeta,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white54, width: 3),
                    ),
                    child: const Icon(Icons.bolt_rounded, size: 48, color: Tema.oscuro),
                  ),
                  const SizedBox(height: 14),
                  const Text('Pago de Servicios',
                      style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Recargas, luz, agua, internet y más', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Theme(
                  data: _tema(context),
                  child: Form(
                    key: _formulario,
                    child: AutofillGroup(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Text('Iniciar sesión',
                            style: TextStyle(color: Tema.oscuro, fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 18),
                        if (aviso != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: Tema.decoracionTarjeta(color: Tema.ambar.withValues(alpha: 0.15)),
                            child: Text(aviso, style: const TextStyle(fontSize: 13)),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _usuario,
                          autofillHints: const [AutofillHints.username],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                              labelText: 'Usuario', prefixIcon: Icon(Icons.person_outline)),
                          validator: (v) => (v == null || v.trim().length < 4) ? 'Escribe tu usuario' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _contrasena,
                          obscureText: _ocultar,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _entrar(),
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _ocultar ? 'Mostrar' : 'Ocultar',
                              icon: Icon(_ocultar ? Icons.visibility : Icons.visibility_off),
                              onPressed: () => setState(() => _ocultar = !_ocultar),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Escribe tu contraseña' : null,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          Text(_error!, style: const TextStyle(color: Tema.rojo)),
                        ],
                        const SizedBox(height: 28),
                        FilledButton(
                          onPressed: _enviando ? null : _entrar,
                          child: _enviando
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('Entrar'),
                        ),
                        if (_enviando)
                          const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text('Conectando... la primera vez del día puede tardar hasta un minuto.',
                                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Tema.oscuro2)),
                          ),
                        const SizedBox(height: 16),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Text('¿No tienes cuenta?', style: TextStyle(color: Tema.oscuro)),
                          TextButton(
                            onPressed: _enviando
                                ? null
                                : () async {
                                    final usuario = await Navigator.push<String>(
                                        context, MaterialPageRoute(builder: (_) => const RegistroPantalla()));
                                    if (usuario != null && context.mounted) {
                                      _usuario.text = usuario;
                                      mostrarMensaje(context, 'Cuenta creada. Ya puedes iniciar sesión.');
                                    }
                                  },
                            child: const Text('Regístrate', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
