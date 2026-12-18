import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/entities/uso_cupon_entity.dart';
import '../../theme/app_theme.dart';

/// «¡Cupón Usado!» (TK-0359): el código único de 24 horas que se muestra en el establecimiento.
///
/// Se abre al confirmar el uso y también desde «Ver código» en la tarjeta mientras el código siga vigente. Si el servidor es
/// anterior al código (sin `codigo`), solo avisa que el cupón se usó.
///
/// TK-0495: si el cupón tiene la dirección o el WhatsApp del local, debajo del código salen el ícono de Maps (cómo llegar) y el de
/// WhatsApp (dudas y consultas con el establecimiento).
class CuponUsadoDialog extends StatefulWidget {
  final UsoCuponEntity uso;

  /// true cuando se abre de nuevo desde la tarjeta (el cupón ya se había usado antes).
  final bool reabierto;

  /// Abre un enlace fuera del app (Maps, WhatsApp). Se puede reemplazar en las pruebas.
  final Future<bool> Function(Uri enlace) abrirEnlace;

  const CuponUsadoDialog({super.key, required this.uso, this.reabierto = false, this.abrirEnlace = _abrirFueraDelApp});

  static Future<bool> _abrirFueraDelApp(Uri enlace) => launchUrl(enlace, mode: LaunchMode.externalApplication);

  @override
  State<CuponUsadoDialog> createState() => _CuponUsadoDialogState();
}

class _CuponUsadoDialogState extends State<CuponUsadoDialog> {
  bool _copiado = false;

  UsoCuponEntity get uso => widget.uso;

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: uso.codigo));
    if (!mounted) return;
    setState(() => _copiado = true);
  }

  Future<void> _abrir(String enlace, String queAbre) async {
    final uri = Uri.tryParse(enlace);
    var abierto = false;
    try {
      abierto = uri != null && await widget.abrirEnlace(uri);
    } catch (_) {
      abierto = false;
    }
    if (!abierto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir $queAbre'), backgroundColor: Colors.red),
      );
    }
  }

  /// Una fila tocable del bloque «Ubicación y contacto»: ícono de la app, título y detalle.
  Widget _filaContacto({required Key clave, required Widget icono, required String titulo, required String detalle, required VoidCallback alTocar}) {
    return InkWell(
      key: clave,
      onTap: alTocar,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
              child: icono,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.navy)),
                  Text(detalle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600), maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  /// «Ubicación y contacto del local»: solo con lo que el cupón tenga cargado.
  Widget _contactoDelLocal() {
    final direccion = uso.direccion;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 2),
            child: Text(
              'Dudas o consultas con ${uso.establecimiento}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
            ),
          ),
          if (uso.tieneUbicacion)
            _filaContacto(
              clave: const Key('cupon_ubicacion'),
              icono: const Icon(Icons.location_on, size: 20, color: Color(0xFF4285F4)),
              titulo: 'Cómo llegar',
              detalle: direccion ?? 'Ver ubicación en Google Maps',
              alTocar: () => _abrir(uso.ubicacionUrl!, 'Google Maps'),
            ),
          if (uso.tieneWhatsapp)
            _filaContacto(
              clave: const Key('cupon_whatsapp'),
              icono: const FaIcon(FontAwesomeIcons.whatsapp, size: 20, color: Color(0xFF25D366)),
              titulo: 'Escribir por WhatsApp',
              detalle: uso.whatsapp ?? 'Abrir chat con el local',
              alTocar: () => _abrir(uso.whatsappUrl!, 'WhatsApp'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vigente = uso.vigente;
    final verde = Colors.green.shade600;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      backgroundColor: Colors.white,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: verde, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 36),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.reabierto ? 'Tu código del cupón' : '¡Cupón Usado!',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.navy),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              uso.tieneCodigo
                  ? (widget.reabierto ? 'Muéstralo en ${uso.establecimiento}' : 'Cupón usado exitosamente')
                  : 'Cupón usado exitosamente',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            if (uso.tieneCodigo) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFE082)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.qr_code_2, size: 20, color: Colors.grey.shade700),
                        const SizedBox(width: 6),
                        Text('Código del cupón:', style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: _copiar,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: Text(
                          uso.codigo,
                          key: const Key('cupon_codigo'),
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 4, color: AppTheme.navy),
                        ),
                      ),
                    ),
                    Text(
                      _copiado ? 'Código copiado' : 'Toca el código para copiarlo',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    const Divider(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.schedule, size: 18, color: vigente ? Colors.orange.shade800 : Colors.red.shade700),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            vigente
                                ? (widget.reabierto
                                    ? 'Vence en ${uso.restanteTexto}'
                                    : 'Válido por ${uso.horasVigencia} horas')
                                : 'Código vencido',
                            key: const Key('cupon_vigencia'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: vigente ? Colors.orange.shade800 : Colors.red.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (uso.tieneUbicacion || uso.tieneWhatsapp) ...[
              const SizedBox(height: 14),
              _contactoDelLocal(),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Entendido', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
