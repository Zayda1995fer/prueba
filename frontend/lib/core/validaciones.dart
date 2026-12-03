/// Validaciones del formulario, idénticas a las del backend (ReglasValidacion,
/// ContrasenaSeguraValidator, TelefonoMexicanoValidator y las anotaciones de los Request).
/// Así el usuario ve el error antes de enviar, y el backend sigue siendo la validación final.
class Validaciones {
  Validaciones._();

  static const String _letras = 'A-Za-zÁÉÍÓÚÜÑáéíóúüñ';

  // Mismos patrones que el backend (ReglasValidacion.java)
  static final RegExp nombrePersona = RegExp('^[$_letras]+( [$_letras]+)*\$');
  static final RegExp empresa = RegExp('^[${_letras}0-9 .,&\'-]+\$');
  static final RegExp curp = RegExp(r'^[A-Z]{4}[0-9]{6}[HM][A-Z]{5}[A-Z0-9]{2}$');
  static final RegExp rfc = RegExp(r'^[A-ZÑ&]{4}[0-9]{6}[A-Z0-9]{3}$');
  static final RegExp correo = RegExp(
      r'^(?!.*\.\.)[a-z0-9]([a-z0-9._%+-]*[a-z0-9])?@[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*\.[a-z]{2,}$');
  static final RegExp usuario = RegExp(r'^[A-Za-z0-9._-]+$');
  static final RegExp calle = RegExp('^[${_letras}0-9 #.,\'-]+\$');
  static final RegExp numeroDomicilio = RegExp('^[${_letras}0-9#/-]+\$');
  static final RegExp colonia = RegExp('^[${_letras}0-9 .,\'-]+\$');
  static final RegExp soloLetrasYSignos = RegExp('^[$_letras .\'-]+\$');
  static final RegExp codigoPostal = RegExp(r'^[0-9]{5}$');
  static final RegExp numeroCuenta = RegExp(r'^[0-9]{10}$');
  static final RegExp referencia = RegExp(r'^[A-Za-z0-9]{5,45}$');
  static final RegExp codigo2fa = RegExp(r'^[0-9]{6}$');

  static const List<String> estadosCiviles = [
    'Soltero(a)', 'Casado(a)', 'Divorciado(a)', 'Viudo(a)', 'Unión libre',
  ];

  // Mismas contraseñas "comunes" que rechaza el backend
  static const List<String> _comunes = [
    'password', 'contrasena', 'qwerty', 'qwertyuiop', 'admin', 'administrador',
    'login', 'usuario', 'master', 'abc', 'abcdef', 'abcdefgh', 'asdfgh', 'asdfghjkl',
    '12345678', '123456789', '1234567890', 'contrasena123', 'password123',
  ];

  // ---------------- Textos con patrón y longitud ----------------

  static String? texto(String? v, String etiqueta, RegExp patron, int min, int max,
      {bool obligatorio = true}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return obligatorio ? '$etiqueta es obligatorio' : null;
    if (t.length < min || t.length > max) return '$etiqueta debe tener entre $min y $max caracteres';
    if (!patron.hasMatch(t)) return '$etiqueta tiene caracteres no permitidos';
    return null;
  }

  static String? nombre(String? v, String etiqueta, {bool obligatorio = true}) =>
      texto(v, etiqueta, nombrePersona, 2, 40, obligatorio: obligatorio);

  static String? ocupacion(String? v) => texto(v, 'La ocupación', nombrePersona, 3, 60);

  static String? empresaValida(String? v) => texto(v, 'La empresa', empresa, 2, 80);

  // ---------------- CURP / RFC ----------------

  static String? curpValida(String? v) {
    final t = (v ?? '').trim().toUpperCase();
    if (t.isEmpty) return 'La CURP es obligatoria';
    if (t.length != 18) return 'La CURP debe tener 18 caracteres';
    if (!curp.hasMatch(t)) return 'La CURP no tiene el formato oficial (letras, fecha, H/M y clave)';
    return null;
  }

  static String? rfcValido(String? v) {
    final t = (v ?? '').trim().toUpperCase();
    if (t.isEmpty) return 'El RFC es obligatorio';
    if (t.length != 13) return 'El RFC de persona física debe tener 13 caracteres';
    if (!rfc.hasMatch(t)) return 'El RFC no tiene el formato oficial (4 letras, 6 dígitos de fecha y 3 de homoclave)';
    return null;
  }

  // ---------------- Coherencia CURP/RFC con los datos (CurpRfcValidator del backend) ----------------

  static const _acentos = {
    'Á': 'A', 'É': 'E', 'Í': 'I', 'Ó': 'O', 'Ú': 'U', 'Ü': 'U', 'Ñ': 'N',
  };

  static String _soloLetras(String? texto) {
    final buffer = StringBuffer();
    for (final letra in (texto ?? '').trim().toUpperCase().split('')) {
      final sinAcento = _acentos[letra] ?? letra;
      if (RegExp('[A-Z]').hasMatch(sinAcento)) buffer.write(sinAcento);
    }
    return buffer.toString();
  }

  static String _primeraLetra(String? texto) {
    final limpio = _soloLetras(texto);
    return limpio.isEmpty ? 'X' : limpio[0];
  }

  static String _primeraVocalInterna(String? texto) {
    final limpio = _soloLetras(texto);
    for (var i = 1; i < limpio.length; i++) {
      if ('AEIOU'.contains(limpio[i])) return limpio[i];
    }
    return 'X';
  }

  /// Las 4 letras con que empiezan la CURP y el RFC: paterno, vocal interna del paterno, materno y nombre.
  static String letrasEsperadas(String? paterno, String? materno, String? nombre) =>
      _primeraLetra(paterno) + _primeraVocalInterna(paterno) + _primeraLetra(materno) + _primeraLetra(nombre);

  static String fechaEsperada(DateTime f) =>
      '${(f.year % 100).toString().padLeft(2, '0')}${f.month.toString().padLeft(2, '0')}${f.day.toString().padLeft(2, '0')}';

  /// Revisa que la CURP corresponda a lo que la persona escribió. Si aún faltan datos no marca error.
  static String? curpCoherente(String? curp, {String? paterno, String? materno, String? nombre, DateTime? fecha, String? sexo}) {
    final t = (curp ?? '').trim().toUpperCase();
    final sinNombres = _soloLetras(paterno).isEmpty || _soloLetras(nombre).isEmpty;
    if (t.length >= 4 && !sinNombres && t.substring(0, 4) != letrasEsperadas(paterno, materno, nombre)) {
      return 'Las 4 primeras letras deben ser ${letrasEsperadas(paterno, materno, nombre)} según tu nombre y apellidos';
    }
    if (t.length >= 10 && fecha != null && t.substring(4, 10) != fechaEsperada(fecha)) {
      return 'La fecha en la CURP debe ser ${fechaEsperada(fecha)} (año, mes y día de nacimiento)';
    }
    if (t.length >= 11 && sexo != null && t[10] != sexo) {
      return 'La letra ${t[10]} de la CURP no coincide con el sexo elegido ($sexo)';
    }
    return null;
  }

  static String? rfcCoherente(String? rfc, {String? paterno, String? materno, String? nombre, DateTime? fecha, String? curp}) {
    final t = (rfc ?? '').trim().toUpperCase();
    final c = (curp ?? '').trim().toUpperCase();
    final sinNombres = _soloLetras(paterno).isEmpty || _soloLetras(nombre).isEmpty;
    if (t.length >= 4 && !sinNombres && t.substring(0, 4) != letrasEsperadas(paterno, materno, nombre)) {
      return 'Las 4 primeras letras deben ser ${letrasEsperadas(paterno, materno, nombre)} según tu nombre y apellidos';
    }
    if (t.length >= 10 && fecha != null && t.substring(4, 10) != fechaEsperada(fecha)) {
      return 'La fecha en el RFC debe ser ${fechaEsperada(fecha)} (año, mes y día de nacimiento)';
    }
    if (t.length >= 10 && c.length >= 10 && (t.substring(0, 4) != c.substring(0, 4) || t.substring(4, 10) != c.substring(4, 10))) {
      return 'El RFC y la CURP no coinciden en letras o fecha';
    }
    return null;
  }

  // ---------------- Correo ----------------

  static String? correoValido(String? v) {
    final t = (v ?? '').trim().toLowerCase();
    if (t.isEmpty) return 'El correo electrónico es obligatorio';
    if (t.length > 100) return 'El correo no debe exceder 100 caracteres';
    if (!correo.hasMatch(t)) return 'El correo electrónico no es válido';
    return null;
  }

  // ---------------- Teléfono (mismas reglas que TelefonoMexicanoValidator) ----------------

  static String? telefono(String? v, {String etiqueta = 'El teléfono', bool obligatorio = true}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return obligatorio ? '$etiqueta es obligatorio' : null;
    if (!RegExp(r'^[0-9]{10}$').hasMatch(t)) {
      return '$etiqueta debe contener solo números y tener exactamente 10 dígitos';
    }
    if (t[0] == '0' || t[0] == '1') return '$etiqueta debe tener una lada válida (no inicia con 0 ni 1)';
    if (t.split('').toSet().length == 1) return '$etiqueta no puede ser una secuencia repetida';
    return null;
  }

  // ---------------- Ingreso mensual ----------------

  static String? ingreso(String? v) {
    final t = (v ?? '').trim();
    final monto = double.tryParse(t);
    if (monto == null || monto <= 0) return 'El ingreso mensual debe ser mayor a cero';
    if (monto > 9999999.99) return 'El ingreso mensual excede el máximo permitido';
    if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(t)) return 'Máximo 7 enteros y 2 decimales';
    return null;
  }

  // ---------------- Usuario y contraseña ----------------

  static String? usuarioValido(String? v) {
    final t = (v ?? '').trim();
    if (t.length < 4 || t.length > 50) return 'El usuario debe tener entre 4 y 50 caracteres';
    if (!usuario.hasMatch(t)) return 'El usuario solo admite letras, números y . _ -, sin espacios ni acentos';
    return null;
  }

  static bool _esComun(String t) {
    final soloLetras = t.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    return _comunes.contains(t.toLowerCase()) || (soloLetras.isNotEmpty && _comunes.contains(soloLetras));
  }

  /// Mismas reglas que ContrasenaSeguraValidator; además no debe contener el usuario (como el backend al registrar).
  static String? contrasena(String? v, {String? usuario}) {
    final t = v ?? '';
    if (t.isEmpty) return 'La contraseña es obligatoria';
    if (t.length < 8) return 'La contraseña debe tener al menos 8 caracteres';
    if (t.length > 72) return 'La contraseña no puede exceder 72 caracteres';
    if (t.contains(' ')) return 'La contraseña no puede contener espacios';
    if (!t.contains(RegExp('[A-ZÁÉÍÓÚÑ]'))) return 'Debe incluir al menos una letra mayúscula';
    if (!t.contains(RegExp('[a-záéíóúñ]'))) return 'Debe incluir al menos una letra minúscula';
    if (!t.contains(RegExp('[0-9]'))) return 'Debe incluir al menos un número';
    if (!t.contains(RegExp(r'[^A-Za-z0-9]'))) return 'Debe incluir al menos un carácter especial (! # % & * . _ -)';
    if (_esComun(t)) {
      return 'La contraseña es demasiado común, elige una menos predecible';
    }
    if (usuario != null && usuario.trim().length >= 3 && t.toLowerCase().contains(usuario.trim().toLowerCase())) {
      return 'La contraseña no puede contener el nombre de usuario';
    }
    return null;
  }

  /// Lista de requisitos para mostrarla en vivo mientras se escribe la contraseña.
  static List<({String texto, bool cumple})> requisitosContrasena(String? v, {String? usuario}) {
    final t = v ?? '';
    return [
      (texto: 'Entre 8 y 72 caracteres, sin espacios', cumple: t.length >= 8 && t.length <= 72 && !t.contains(' ')),
      (texto: 'Una letra mayúscula', cumple: t.contains(RegExp('[A-ZÁÉÍÓÚÑ]'))),
      (texto: 'Una letra minúscula', cumple: t.contains(RegExp('[a-záéíóúñ]'))),
      (texto: 'Un número', cumple: t.contains(RegExp('[0-9]'))),
      (texto: 'Un símbolo (! # % & * . _ -)', cumple: t.contains(RegExp(r'[^A-Za-z0-9]'))),
      (texto: 'No es común ni contiene tu usuario', cumple: t.isNotEmpty && !_esComun(t) && (usuario == null || usuario.trim().length < 3 || !t.toLowerCase().contains(usuario.trim().toLowerCase()))),
    ];
  }

  // ---------------- Domicilio ----------------

  static String? calleValida(String? v) => texto(v, 'La calle', calle, 2, 60);
  static String? numeroExterior(String? v) => texto(v, 'El número exterior', numeroDomicilio, 1, 10);
  static String? numeroInterior(String? v) => texto(v, 'El número interior', numeroDomicilio, 1, 10, obligatorio: false);
  static String? coloniaValida(String? v) => texto(v, 'La colonia', colonia, 2, 60);
  static String? municipioEstado(String? v, String etiqueta) => texto(v, etiqueta, soloLetrasYSignos, 2, 60);

  static String? cp(String? v) {
    final t = (v ?? '').trim();
    if (!codigoPostal.hasMatch(t)) return 'El código postal debe tener 5 dígitos';
    return null;
  }

  // ---------------- Edad ----------------

  static String? edad(DateTime? nacimiento) {
    if (nacimiento == null) return 'La fecha de nacimiento es obligatoria';
    final hoy = DateTime.now();
    int anios = hoy.year - nacimiento.year;
    if (hoy.month < nacimiento.month || (hoy.month == nacimiento.month && hoy.day < nacimiento.day)) anios--;
    if (anios < 18) return 'El cliente debe ser mayor de edad (18 años o más)';
    if (anios > 120) return 'La fecha de nacimiento no es válida';
    return null;
  }

  // ---------------- Pago ----------------

  static String? referenciaValida(String? v) {
    final t = (v ?? '').trim();
    if (!referencia.hasMatch(t)) return 'La referencia lleva de 5 a 45 letras o números, sin espacios';
    return null;
  }

  static String? montoEnRango(String? v, double minimo, double maximo) {
    final t = (v ?? '').trim();
    final monto = double.tryParse(t);
    if (monto == null || monto <= 0) return 'Escribe el monto a pagar';
    if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(t)) return 'Máximo 2 decimales';
    if (monto < minimo || monto > maximo) return 'El monto debe estar entre $minimo y $maximo';
    return null;
  }
}
