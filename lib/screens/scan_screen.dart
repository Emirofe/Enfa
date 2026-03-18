import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../config/theme.dart';
import '../models/event.dart';
import '../providers/providers.dart';
import '../services/ocr_service.dart';
import '../widgets/common_widgets.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanController;
  late Animation<double> _scanLine;
  final OcrService _ocrService = OcrService();
  final ImagePicker _picker = ImagePicker();

  bool _scanning = false;
  bool _hasResult = false;
  String _recognizedText = '';
  List<ParsedMedication> _medications = [];

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
    _scanLine = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanController.dispose();
    _ocrService.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        _scanning = true;
        _hasResult = false;
      });

      // OCR
      final text = await _ocrService.recognizeText(image.path);
      final meds = _ocrService.extractMedications(text);

      setState(() {
        _recognizedText = text;
        _medications = meds;
        _scanning = false;
        _hasResult = true;
      });
    } catch (e) {
      setState(() => _scanning = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al escanear: $e'),
            backgroundColor: AppTheme.alertRed,
          ),
        );
      }
    }
  }

  Future<void> _addAllMedications() async {
    final now = DateTime.now();
    for (final med in _medications) {
      final event = AgendaEvent(
        id: const Uuid().v4(),
        title: med.name,
        dateTime: DateTime(now.year, now.month, now.day, 8, 0),
        type: EventType.medication,
        dose: med.dose,
        frequency: med.frequency,
      );
      await ref.read(eventsProvider.notifier).addEvent(event);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_medications.length} medicamento${_medications.length == 1 ? '' : 's'} agregado${_medications.length == 1 ? '' : 's'}',
          ),
          backgroundColor: AppTheme.confirmGreen,
        ),
      );
      setState(() {
        _hasResult = false;
        _recognizedText = '';
        _medications = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Container(
        decoration: isDarkMode
            ? const BoxDecoration(gradient: AppTheme.primaryGradient)
            : BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 24, 0),
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Escanear Receta',
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: _hasResult
                    ? _buildResultView(isDarkMode)
                    : _buildScanView(isDarkMode),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanView(bool isDarkMode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 6),

          // Vista previa de escaneo (más pequeña)
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDarkMode
                    ? Colors.white.withValues(alpha: 0.06)
                    : AppTheme.borderLight,
              ),
            ),
            child: Stack(
              children: [
                // Esquinas del marco
                CustomPaint(
                  size: const Size(double.infinity, 220),
                  painter: _ScanFramePainter(
                    color: AppTheme.accentOrange,
                    progress: _scanLine.value,
                  ),
                ),

                // Línea de escaneo animada (SIEMPRE activa)
                AnimatedBuilder(
                  animation: _scanLine,
                  builder: (context, child) {
                    return Positioned(
                      top: 25 + (_scanLine.value * 170),
                      left: 30,
                      right: 30,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              _scanning
                                  ? AppTheme.confirmGreen
                                  : AppTheme.accentOrange
                                      .withValues(alpha: 0.6),
                              Colors.transparent,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (_scanning
                                      ? AppTheme.confirmGreen
                                      : AppTheme.accentOrange)
                                  .withValues(alpha: 0.4),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // Contenido central
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _scanning
                            ? Icons.document_scanner_rounded
                            : Icons.photo_camera_rounded,
                        size: 46,
                        color: isDarkMode
                            ? AppTheme.textMuted.withValues(alpha: 0.4)
                            : AppTheme.textMutedLight.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _scanning
                            ? 'Leyendo tu receta...'
                            : 'Aquí aparecerá tu receta',
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: isDarkMode
                                      ? AppTheme.textMuted
                                          .withValues(alpha: 0.5)
                                      : AppTheme.textMutedLight,
                                  fontSize: 15,
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Botones de acción
          if (!_scanning) ...[
            // Botón principal - Tomar Foto (naranja)
            LargeButton(
              label: 'Tomar Foto',
              icon: Icons.camera_alt_rounded,
              onPressed: () => _pickAndScan(ImageSource.camera),
              height: 60, // Ligeramente más pequeño
            ),

            const SizedBox(height: 14),

            // Botón secundario - Elegir del teléfono
            GestureDetector(
              onTap: () => _pickAndScan(ImageSource.gallery),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14), // Ligeramente más pequeño
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDarkMode
                        ? Colors.white.withValues(alpha: 0.1)
                        : AppTheme.borderLight,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.photo_library_rounded,
                      color: isDarkMode
                          ? AppTheme.textLight
                          : AppTheme.textMainLight,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        'Buscar en mis Fotos',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: isDarkMode
                                  ? AppTheme.textLight
                                  : AppTheme.textMainLight,
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Center(
              child: CircularProgressIndicator(color: AppTheme.accentOrange),
            ),
            const SizedBox(height: 10),
            Text(
              'Leyendo los medicamentos...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.accentOrange,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],

          const SizedBox(height: 20),

          // Instrucciones (mejoradas para adultos)
          if (!_scanning)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Para una buena lectura:',
                    style: Theme.of(context)
                        .textTheme
                        .displaySmall
                        ?.copyWith(fontSize: 17),
                  ),
                  const SizedBox(height: 10),
                  _tipRow(Icons.light_mode_rounded,
                      'Busca un lugar con buena luz'),
                  _tipRow(Icons.crop_square_rounded,
                      'Pon la receta completa en la foto'),
                  _tipRow(Icons.text_fields_rounded,
                      'Las letras deben verse claras'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tipRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.accentOrange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultView(bool isDarkMode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Success banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppTheme.greenGradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.confirmGreen.withValues(alpha: 0.4),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 34,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '¡Receta escaneada!',
                        style: AppTheme.heading3.copyWith(color: Colors.white),
                      ),
                      Text(
                        'Se detectaron ${_medications.length} medicamento${_medications.length == 1 ? '' : 's'}',
                        style: AppTheme.captionText.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Texto extraído
          Text(
            'Texto extraído:',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          GlassCard(
            margin: EdgeInsets.zero,
            child: Text(
              _recognizedText.isNotEmpty
                  ? _recognizedText
                  : 'No se detectó texto',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                height: 1.7,
                color: isDarkMode ? AppTheme.textLight : AppTheme.textMainLight,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Medicamentos detectados
          Text(
            'Medicamentos detectados:',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),

          if (_medications.isEmpty)
            GlassCard(
              margin: EdgeInsets.zero,
              child: Text(
                'No se detectaron medicamentos. Puedes agregarlos manualmente.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDarkMode
                      ? AppTheme.textMuted
                      : AppTheme.textMutedLight,
                ),
              ),
            )
          else
            ...List.generate(_medications.length, (index) {
              final med = _medications[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDarkMode
                        ? AppTheme.accentOrange.withValues(alpha: 0.2)
                        : AppTheme.borderLight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppTheme.accentOrange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.medication_rounded,
                        color: AppTheme.accentOrange,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            med.name,
                            style: Theme.of(
                              context,
                            ).textTheme.displaySmall?.copyWith(fontSize: 16),
                          ),
                          Text(
                            '${med.dose} · ${med.frequency}',
                            style: AppTheme.captionText.copyWith(
                              color: isDarkMode
                                  ? null
                                  : AppTheme.textMutedLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.confirmGreen,
                      size: 24,
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 20),

          // Botones de acción
          if (_medications.isNotEmpty)
            LargeButton(
              label: 'Agregar a Kuidia',
              icon: Icons.add_circle_rounded,
              onPressed: () => _addAllMedications(),
              gradientColors: [
                AppTheme.confirmGreen,
                AppTheme.confirmGreenDark,
              ],
              shadow: AppTheme.glowGreen,
              height: 66,
            ),

          const SizedBox(height: 10),
          LargeButton(
            label: 'Escanear otra vez',
            icon: Icons.camera_alt_rounded,
            onPressed: () {
              setState(() {
                _hasResult = false;
                _recognizedText = '';
                _medications = [];
              });
            },
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

// Pintor del marco de escaneo
class _ScanFramePainter extends CustomPainter {
  final Color color;
  final double progress;

  _ScanFramePainter({required this.color, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const corner = 35.0;
    const offset = 25.0;

    // Esquina superior izquierda
    canvas.drawLine(
      Offset(offset, offset + corner),
      Offset(offset, offset),
      paint,
    );
    canvas.drawLine(
      Offset(offset, offset),
      Offset(offset + corner, offset),
      paint,
    );

    // Esquina superior derecha
    canvas.drawLine(
      Offset(size.width - offset - corner, offset),
      Offset(size.width - offset, offset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - offset, offset),
      Offset(size.width - offset, offset + corner),
      paint,
    );

    // Esquina inferior izquierda
    canvas.drawLine(
      Offset(offset, size.height - offset - corner),
      Offset(offset, size.height - offset),
      paint,
    );
    canvas.drawLine(
      Offset(offset, size.height - offset),
      Offset(offset + corner, size.height - offset),
      paint,
    );

    // Esquina inferior derecha
    canvas.drawLine(
      Offset(size.width - offset - corner, size.height - offset),
      Offset(size.width - offset, size.height - offset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - offset, size.height - offset - corner),
      Offset(size.width - offset, size.height - offset),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
