import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';

/// Guarda un documento en el celular. El visor solo lo previsualiza (queda en la carpeta temporal de la app, donde la persona no lo
/// encuentra): «Descargar» abre el «Guardar como» del sistema, sin pedir permisos de almacenamiento (igual que el ticket de eventos).
typedef GuardarEnElCelular = Future<String?> Function(String nombre, Uint8List bytes);
typedef ObtenerBytes = Future<Uint8List> Function(String url);

Future<String?> guardarEnElCelular(String nombre, Uint8List bytes) {
  return FilePicker.platform.saveFile(
    dialogTitle: 'Guardar documento',
    fileName: nombre,
    bytes: bytes,
    type: FileType.custom,
    allowedExtensions: [nombre.split('.').last],
  );
}

Future<Uint8List> bajarBytes(String url) async {
  final respuesta = await http.get(Uri.parse(ApiConstants.normalizeUrl(url))).timeout(ApiConstants.receiveTimeout);
  if (respuesta.statusCode != 200) throw Exception('HTTP ${respuesta.statusCode}');
  return respuesta.bodyBytes;
}

/// «Contrato de Financiamiento» + «pdf» → «contrato-de-financiamiento.pdf».
String nombreDeArchivo(String titulo, String extension) {
  const conTilde = 'áéíóúüñ';
  const sinTilde = 'aeiouun';
  var base = titulo.toLowerCase();
  for (var i = 0; i < conTilde.length; i++) {
    base = base.replaceAll(conTilde[i], sinTilde[i]);
  }
  base = base.replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return '${base.isEmpty ? 'documento' : base}.${extension.toLowerCase()}';
}

/// Baja el documento y lo guarda, avisando del resultado. No avisa nada si la persona cierra el «Guardar como».
Future<void> descargarDocumento(
  BuildContext context, {
  required String url,
  required String nombre,
  ObtenerBytes obtener = bajarBytes,
  GuardarEnElCelular guardar = guardarEnElCelular,
}) async {
  final avisos = ScaffoldMessenger.of(context);
  void aviso(String texto, {bool error = false}) {
    avisos
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texto), backgroundColor: error ? Colors.redAccent : Colors.green, behavior: SnackBarBehavior.floating),
      );
  }

  try {
    avisos.showSnackBar(const SnackBar(content: Text('Descargando…'), behavior: SnackBarBehavior.floating));
    final bytes = await obtener(url);
    avisos.hideCurrentSnackBar();
    final destino = await guardar(nombre, bytes);
    if (destino != null) aviso('Documento guardado en tu celular.');
  } catch (_) {
    aviso('No pudimos descargar el documento. Revisa tu conexión e inténtalo de nuevo.', error: true);
  }
}
