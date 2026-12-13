import 'package:flutter_test/flutter_test.dart';
import 'package:arequipagocreditos/core/utils/documentos_registro_conductor.dart';

void main() {
  String? falta({bool esIOS = false, bool dniYLicencia = true, bool recibo = true, bool fotoPerfil = true}) {
    return faltaEnDocumentosConductor(
      esIOS: esIOS,
      dniAnverso: dniYLicencia,
      dniReverso: dniYLicencia,
      licenciaAnverso: dniYLicencia,
      licenciaReverso: dniYLicencia,
      recibo: recibo,
      fotoPerfil: fotoPerfil,
    );
  }

  test('con todo adjunto no falta nada', () {
    expect(falta(), isNull);
  });

  test('en Android no se avanza sin el recibo de luz o agua', () {
    expect(falta(recibo: false), 'Adjunta el recibo de luz o agua');
  });

  test('en Android no se avanza sin la foto de perfil', () {
    expect(falta(fotoPerfil: false), 'Sube tu foto de perfil (rostro claro)');
  });

  test('en iOS la foto y el recibo siguen opcionales', () {
    expect(falta(esIOS: true, recibo: false, fotoPerfil: false), isNull);
  });

  test('el DNI y la licencia siguen obligatorios, también en iOS', () {
    expect(falta(esIOS: true, dniYLicencia: false), 'Adjunta el anverso de tu DNI');
  });
}
