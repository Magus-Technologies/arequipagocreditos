/// Lo que falta en el paso «Documentos» del registro de conductor; null si está completo.
///
/// El DNI y la licencia son obligatorios siempre. La foto y el recibo de luz o agua lo son en Android;
/// en iOS siguen opcionales, como en el registro de pasajero.
String? faltaEnDocumentosConductor({
  required bool esIOS,
  required bool dniAnverso,
  required bool dniReverso,
  required bool licenciaAnverso,
  required bool licenciaReverso,
  required bool recibo,
  required bool fotoPerfil,
}) {
  if (!dniAnverso) return 'Adjunta el anverso de tu DNI';
  if (!dniReverso) return 'Adjunta el reverso de tu DNI';
  if (!licenciaAnverso) return 'Adjunta el anverso de tu licencia de conducir';
  if (!licenciaReverso) return 'Adjunta el reverso de tu licencia de conducir';
  if (esIOS) return null;
  if (!recibo) return 'Adjunta el recibo de luz o agua';
  if (!fotoPerfil) return 'Sube tu foto de perfil (rostro claro)';
  return null;
}
