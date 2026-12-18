import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/financiamiento_servicio_provider.dart';
import '../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/descargar_documento.dart';
import '../widgets/image_full_screen_view.dart';
import 'pdf_viewer_page.dart';
import 'signature/firma_documento_page.dart';

class DocumentosFirmadosPage extends StatefulWidget {
  /// false cuando esta pantalla vive como pestaña raíz de [MainShellPage].
  final bool showBackButton;

  /// Solo para pruebas: cómo se bajan y se guardan los documentos.
  final ObtenerBytes obtener;
  final GuardarEnElCelular guardar;

  const DocumentosFirmadosPage({super.key, this.showBackButton = true, this.obtener = bajarBytes, this.guardar = guardarEnElCelular});

  @override
  State<DocumentosFirmadosPage> createState() => _DocumentosFirmadosPageState();
}

class _DocumentosFirmadosPageState extends State<DocumentosFirmadosPage> {
  /// Pestaña elegida: «Activos» o «Finalizados».
  bool _verFinalizados = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final conductorId = context.read<AuthProvider>().currentUser?.idConductor ?? 0;
      if (conductorId != 0) {
        context.read<FinanciamientoServicioProvider>().loadDocumentosFirmados(conductorId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primary,
              AppTheme.primary.withAlpha((0.8 * 255).toInt()),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Consumer<FinanciamientoServicioProvider>(
                    builder: (context, provider, child) {
                      if (provider.isLoading) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (provider.error != null) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline, size: 80, color: Colors.red.shade400),
                              const SizedBox(height: 16),
                              Text(
                                'Error al cargar documentos',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                provider.error!,
                                style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      }

                      final listado = provider.documentosFirmados;
                      if (listado == null || listado.documentos.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.description_outlined, size: 80, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text(
                                'Sin documentos firmados',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Aún no tienes documentos firmados',
                                style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        );
                      }

                      final activos = listado.documentos.where((d) => !d.finalizado).toList();
                      final finalizados = listado.documentos.where((d) => d.finalizado).toList();
                      final visibles = _verFinalizados ? finalizados : activos;

                      return Column(
                        children: [
                          _buildResumen(listado.resumen),
                          _buildPestanas(activos.length, finalizados.length),
                          Expanded(
                            child: visibles.isEmpty
                                ? Center(
                                    child: Text(
                                      _verFinalizados ? 'No tienes documentos finalizados' : 'No tienes documentos activos',
                                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                    itemCount: visibles.length,
                                    itemBuilder: (context, index) => _buildDocumentCard(visibles[index]),
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              if (widget.showBackButton)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha((0.3 * 255).toInt()),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.navy, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                )
              else
                const SizedBox(width: 48),
              const Expanded(
                child: Text(
                  'Documentos Firmados',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha((0.3 * 255).toInt()),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withAlpha((0.3 * 255).toInt()),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha((0.5 * 255).toInt()),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.folder_special, color: AppTheme.navy, size: 24),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mis Documentos',
                        style: TextStyle(
                          color: AppTheme.navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Contratos y afiliaciones',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumen(dynamic resumen) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.navy,
              AppTheme.navyClaro,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.15 * 255).toInt()),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              resumen.nombreConductor,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'DNI: ${resumen.nroDocumento}',
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
            const SizedBox(height: 20),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(child: _buildResumenItem('Total', resumen.totalDocumentos.toString(), Icons.folder_copy)),
                  VerticalDivider(color: Colors.white24, thickness: 1, width: 1),
                  Expanded(child: _buildResumenItem('Contratos', resumen.contratos.toString(), Icons.description)),
                  VerticalDivider(color: Colors.white24, thickness: 1, width: 1),
                  Expanded(child: _buildResumenItem('Afiliación', resumen.afiliaciones.toString(), Icons.person_add)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPestanas(int activos, int finalizados) {
    Widget pestana(String texto, IconData icono, bool finalizadosDeEsta) {
      final elegida = _verFinalizados == finalizadosDeEsta;
      return Expanded(
        child: Material(
          color: elegida ? AppTheme.primary : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            key: Key(finalizadosDeEsta ? 'docs_tab_finalizados' : 'docs_tab_activos'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _verFinalizados = finalizadosDeEsta),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icono, size: 17, color: AppTheme.navy),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      texto,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppTheme.navy),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          pestana('Activos ($activos)', Icons.description_outlined, false),
          const SizedBox(width: 8),
          pestana('Finalizados ($finalizados)', Icons.task_alt, true),
        ],
      ),
    );
  }

  Widget _buildResumenItem(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primary, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ],
      ),
    );
  }

  /// Firma el documento pendiente (contrato, adenda o documento adicional) desde Mis Documentos.
  /// Usa el mismo flujo del app (canvas + POST /app/firmar/{tipo}/{id}): el contrato se firma con su financiamiento; la
  /// adenda (`adenda-yango` / `adenda-indriver`) y el documento adicional (`documento-adicional`) con su propio tipo, su
  /// propio id y su propia firma, independiente de la del contrato.
  Future<void> _firmarContrato(dynamic doc) async {
    final bool firmaSeparada = doc.esFirmaSeparada;
    final String nombreDelDocumento = doc.tipo == 'adenda'
        ? 'la adenda'
        : doc.tipo == 'documento_adicional'
            ? 'el documento'
            : 'el contrato';
    final String? pdfUrl = doc.contratoUrl;
    final String? tipoFirma = firmaSeparada ? doc.tipoFirma : 'contrato';
    final int? idDocumento = firmaSeparada ? doc.adendaId : doc.financiamientoId;

    if (pdfUrl == null || pdfUrl.isEmpty || tipoFirma == null || idDocumento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo abrir $nombreDelDocumento para firmar. Intenta más tarde.'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FirmaDocumentoPage(
          title: doc.nombreDocumento,
          pdfUrl: pdfUrl,
          tipo: tipoFirma,
          id: idDocumento,
          // Un documento adicional se firma colocando la firma sobre el propio PDF.
          colocarEnPdf: doc.esDocumentoAdicional,
          onSigned: _recargarDocumentos,
        ),
      ),
    );

    if (mounted) _recargarDocumentos();
  }

  /// Refresca la lista después de firmar (el documento cambia de "pendiente" a firmado).
  void _recargarDocumentos() {
    if (!mounted) return;
    final conductorId = context.read<AuthProvider>().currentUser?.idConductor ?? 0;
    context.read<FinanciamientoServicioProvider>().loadDocumentosFirmados(conductorId);
  }

  Widget _buildDocumentCard(dynamic doc) {
    final bool isFinanciamiento = doc.tipo == 'financiamiento';
    final bool isAdenda = doc.tipo == 'adenda';
    final bool isDocAdicional = doc.tipo == 'documento_adicional';
    final Color accentColor = isFinanciamiento
        ? AppTheme.navy
        : isAdenda
            ? Colors.deepPurple.shade400
            : isDocAdicional
                ? Colors.teal.shade600
                : Colors.green.shade600;
    final IconData icon = isFinanciamiento
        ? Icons.description
        : isAdenda
            ? Icons.history_edu
            : isDocAdicional
                ? Icons.assignment_outlined
                : Icons.person_add;

    final String? rawPdfUrl = doc.contratoUrl ??
        (doc.tipo == 'conductor'
            ? context.read<AuthProvider>().currentUser?.contratoAfiliacionUrl
            : null);
    final String? pdfUrl = (rawPdfUrl != null && rawPdfUrl.isNotEmpty)
        ? ApiConstants.normalizeUrl(rawPdfUrl)
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.06 * 255).toInt()),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      // ExpansionTile pinta su ListTile (y el ripple del tap) sobre el
      // Material ancestro mas cercano. El Container de arriba solo aplica
      // un BoxDecoration (no es Material), asi que sin este Material
      // intermedio el splash queda invisible — Flutter lo advierte en
      // consola con "ListTile background color or ink splashes may be
      // invisible". type: transparency para no tapar el fondo blanco ya
      // pintado por el Container.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: EdgeInsets.zero,
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withAlpha((0.12 * 255).toInt()),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  doc.nombreDocumento,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              if (pdfUrl != null)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.picture_as_pdf, size: 14, color: Colors.red.shade600),
                      const SizedBox(width: 3),
                      Text(
                        'PDF',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              doc.firmado
                  ? 'Firmado el: ${DateFormat('dd/MM/yyyy HH:mm').format(doc.firmadoAt!)}'
                  : 'Pendiente de firma',
              style: TextStyle(
                fontSize: 12,
                color: doc.firmado ? Colors.grey.shade500 : Colors.orange.shade800,
                fontWeight: doc.firmado ? FontWeight.normal : FontWeight.w600,
              ),
            ),
          ),
          children: [
            Divider(height: 1, color: Colors.grey.shade100),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isFinanciamiento) ...[
                    _buildDetailRow(Icons.group, 'Grupo', doc.grupoFinanciamiento ?? '-'),
                    _buildDetailRow(Icons.attach_money, 'Monto', 'S/ ${doc.montoTotal?.toStringAsFixed(2) ?? '0.00'}'),
                    _buildDetailRow(Icons.calendar_month, 'Cuotas', '${doc.cantidadCuotas} (${doc.frecuenciaPago})'),
                  ],
                  if (isAdenda || isDocAdicional) _buildDetailRow(Icons.group, 'Grupo', doc.grupoFinanciamiento ?? '-'),
                  if (isDocAdicional && (doc.descripcion ?? '').isNotEmpty)
                    _buildDetailRow(Icons.notes, 'Detalle', doc.descripcion!),
                  _buildDetailRow(Icons.person, 'Firmado por', doc.nombreFirmante),
                  _buildDetailRow(Icons.work, 'Cargo', doc.cargo),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (doc.firmado)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final url = ApiConstants.normalizeUrl(doc.firmaUrl);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ImageFullScreenView(
                                    imageUrl: url,
                                    heroTag: 'firma_${doc.id}_${doc.tipo}',
                                    title: 'Firma de ${doc.nombreFirmante}',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.image, size: 16),
                            label: const Text('Ver Firma'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.navy,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        )
                      else
                        // Contrato, adenda o documento adicional pendiente: se firma desde acá mismo.
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _firmarContrato(doc),
                            icon: const Icon(Icons.draw_outlined, size: 16),
                            label: const Text('Firmar'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.navy,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      if (pdfUrl != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: Key('doc_ver_${doc.tipo}_${doc.financiamientoId ?? doc.id}'),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PdfViewerPage(
                                    title: doc.nombreDocumento,
                                    pdfUrl: pdfUrl,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.visibility_outlined, size: 16),
                            label: const Text('Ver'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.navy,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (pdfUrl != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => descargarDocumento(
                          context,
                          url: pdfUrl,
                          nombre: nombreDeArchivo(doc.nombreDocumento, 'pdf'),
                          obtener: widget.obtener,
                          guardar: widget.guardar,
                        ),
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Descargar PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: AppTheme.navy,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade400),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.grey.shade700),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: AppTheme.navy),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

}
