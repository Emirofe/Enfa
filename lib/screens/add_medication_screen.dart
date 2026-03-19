import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/event.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';
import '../widgets/time_picker_widget.dart';
import '../widgets/month_calendar_widget.dart';

class AddMedicationScreen extends ConsumerStatefulWidget {
  final AgendaEvent? prefillEvent;

  const AddMedicationScreen({super.key, this.prefillEvent});

  @override
  ConsumerState<AddMedicationScreen> createState() =>
      _AddMedicationScreenState();
}

class _AddMedicationScreenState extends ConsumerState<AddMedicationScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _formController;
  final _nameController = TextEditingController();
  final _doseController = TextEditingController();
  final _descController = TextEditingController();
  final _locationController = TextEditingController();
  String _selectedFrequency = 'Diario';
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  DateTime _selectedDate = DateTime.now();
  DateTime? _startDate;
  DateTime? _endDate;
  int _selectedType = 0;
  bool _saved = false;
  bool _saving = false;
  String? _photoPath;

  bool get _isEditMode => widget.prefillEvent != null;

  final List<String> _frequencies = [
    'Cada 8 hrs',
    'Cada 12 hrs',
    'Diario',
    'Semanal',
  ];

  final List<Map<String, dynamic>> _eventTypes = [
    {
      'icon': Icons.medication_rounded,
      'label': 'Medicamento',
      'color': const Color(0xFFFF6B35),
      'type': EventType.medication,
    },
    {
      'icon': Icons.local_hospital_rounded,
      'label': 'Cita Médica',
      'color': const Color(0xFFFF6B35),
      'type': EventType.appointment,
    },
    {
      'icon': Icons.directions_walk_rounded,
      'label': 'Actividad',
      'color': const Color(0xFFFF6B35),
      'type': EventType.activity,
    },
  ];

  @override
  void initState() {
    super.initState();
    _formController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..forward();

    if (widget.prefillEvent != null) {
      _nameController.text = widget.prefillEvent!.title;
      _doseController.text = widget.prefillEvent!.dose ?? '';
      _descController.text = widget.prefillEvent!.description ?? '';
      _locationController.text = widget.prefillEvent!.location ?? '';
      _selectedFrequency = widget.prefillEvent!.frequency ?? 'Diario';
      _selectedTime = TimeOfDay.fromDateTime(widget.prefillEvent!.dateTime);
      _selectedDate = widget.prefillEvent!.dateTime;
      _selectedType =
          widget.prefillEvent!.type.index.clamp(0, _eventTypes.length - 1);
      _photoPath = widget.prefillEvent!.imagePath;
      _startDate = widget.prefillEvent!.startDate;
      _endDate = widget.prefillEvent!.endDate;
    }
  }

  @override
  void dispose() {
    _formController.dispose();
    _nameController.dispose();
    _doseController.dispose();
    _descController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // ──── Getters del tipo actual ────
  EventType get _currentEventType =>
      _eventTypes[_selectedType]['type'] as EventType;
  bool get _isMedication => _currentEventType == EventType.medication;
  bool get _isAppointment => _currentEventType == EventType.appointment;
  bool get _isActivity => _currentEventType == EventType.activity;

  // ──── Hints dinámicos ────
  String get _nameHint {
    switch (_currentEventType) {
      case EventType.medication:
        return 'Ej: Metformina 500mg';
      case EventType.appointment:
        return 'Ej: Dr. García';
      case EventType.activity:
        return 'Ej: Caminata por el parque';
      case EventType.other:
        return 'Nombre del evento';
    }
  }

  String get _nameLabel {
    switch (_currentEventType) {
      case EventType.medication:
        return 'Nombre del medicamento';
      case EventType.appointment:
        return 'Doctor / Clínica';
      case EventType.activity:
        return 'Nombre de la actividad';
      case EventType.other:
        return 'Nombre';
    }
  }

  // ──── Foto ────
  Future<void> _pickPhoto() async {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        decoration: BoxDecoration(
          color: isDarkMode ? AppTheme.cardDark : Colors.white,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 5,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.textMuted.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Text(
              'Agregar foto',
              style:
                  Theme.of(ctx).textTheme.displayMedium?.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 20),
            _photoOption(
              ctx,
              Icons.camera_alt_rounded,
              'Tomar foto',
              ImageSource.camera,
              isDarkMode,
            ),
            const SizedBox(height: 10),
            _photoOption(
              ctx,
              Icons.photo_library_rounded,
              'Elegir de galería',
              ImageSource.gallery,
              isDarkMode,
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (pickedFile == null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final photoDir = Directory(p.join(appDir.path, 'medication_photos'));
    if (!await photoDir.exists()) {
      await photoDir.create(recursive: true);
    }

    final ext = p.extension(pickedFile.path);
    final fileName = '${const Uuid().v4()}$ext';
    final savedPath = p.join(photoDir.path, fileName);
    await File(pickedFile.path).copy(savedPath);

    setState(() => _photoPath = savedPath);
  }

  Widget _photoOption(
    BuildContext ctx,
    IconData icon,
    String label,
    ImageSource source,
    bool isDarkMode,
  ) {
    return GestureDetector(
      onTap: () => Navigator.pop(ctx, source),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: isDarkMode
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.accentOrange, size: 28),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: isDarkMode ? AppTheme.textLight : AppTheme.textMainLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──── Fecha (solo Cita Médica) ────
  Future<void> _pickDate() async {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: _calendarTheme(isDarkMode),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // ──── Rango de fechas (Medicamento y Actividad) ────
  Future<void> _pickDateRange() async {
    final range = await MonthCalendarRangePicker.show(
      context,
      initialStart: _startDate,
      initialEnd: _endDate,
    );
    if (range != null) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
    }
  }

  // ──── Hora (custom scroll picker) ────
  Future<void> _pickTime() async {
    final time = await ScrollTimePicker.show(
      context,
      initialTime: _selectedTime,
    );
    if (time != null) {
      setState(() => _selectedTime = time);
    }
  }

  // ──── Guardar ────
  Future<void> _saveEvent() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Por favor, escribe un nombre'),
          backgroundColor: AppTheme.alertRed,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final baseDate = _isAppointment ? _selectedDate : DateTime.now();
    final dateTime = DateTime(
      baseDate.year,
      baseDate.month,
      baseDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final scheduledDate =
        (!_isAppointment && dateTime.isBefore(DateTime.now()))
            ? dateTime.add(const Duration(days: 1))
            : dateTime;

    final event = AgendaEvent(
      id: _isEditMode ? widget.prefillEvent!.id : const Uuid().v4(),
      title: _nameController.text.trim(),
      description: _descController.text.trim().isEmpty
          ? null
          : _descController.text.trim(),
      dateTime: scheduledDate,
      type: _eventTypes[_selectedType]['type'] as EventType,
      dose: _isMedication && _doseController.text.trim().isNotEmpty
          ? _doseController.text.trim()
          : null,
      frequency: _isMedication ? _selectedFrequency : null,
      imagePath: _isMedication ? _photoPath : null,
      location: _isAppointment && _locationController.text.trim().isNotEmpty
          ? _locationController.text.trim()
          : null,
      startDate: (_isMedication || _isActivity) ? _startDate : null,
      endDate: (_isMedication || _isActivity) ? _endDate : null,
    );

    if (_isEditMode) {
      await ref
          .read(eventsProvider.notifier)
          .deleteEvent(widget.prefillEvent!.id);
    }
    await ref.read(eventsProvider.notifier).addEvent(event);

    if (mounted) {
      setState(() {
        _saved = true;
        _saving = false;
      });
    }
  }

  Widget _buildAnimatedField(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 500 + (index * 120)),
      curve: Curves.easeOut,
      builder: (context, value, ch) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 25 * (1 - value)),
            child: ch,
          ),
        );
      },
      child: child,
    );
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 24, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: isDarkMode
                            ? Colors.white
                            : AppTheme.textMainLight,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isEditMode ? 'Editar Evento' : 'Agregar Evento',
                      style: Theme.of(context).textTheme.displayMedium,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _saved
                    ? _buildSuccessView()
                    : _buildFormView(isDarkMode),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormView(bool isDarkMode) {
    int fieldIndex = 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ──── Tipo de evento ────
          _buildAnimatedField(
            fieldIndex++,
            _buildTypeSelector(isDarkMode),
          ),

          const SizedBox(height: 24),

          // ──── Nombre ────
          _buildAnimatedField(
            fieldIndex++,
            _buildTextField(
              label: _nameLabel,
              hint: _nameHint,
              controller: _nameController,
              icon: _eventTypes[_selectedType]['icon'] as IconData,
            ),
          ),

          // ──── Campos solo de Medicamento ────
          if (_isMedication) ...[
            const SizedBox(height: 24),
            _buildAnimatedField(
              fieldIndex++,
              _buildTextField(
                label: 'Dosis',
                hint: 'Ej: 1 tableta',
                controller: _doseController,
                icon: Icons.straighten_rounded,
              ),
            ),
            const SizedBox(height: 24),
            _buildAnimatedField(
              fieldIndex++,
              _buildPhotoField(isDarkMode),
            ),
          ],

          // ──── Campo solo de Cita Médica ────
          if (_isAppointment) ...[
            const SizedBox(height: 24),
            _buildAnimatedField(
              fieldIndex++,
              _buildTextField(
                label: 'Lugar (opcional)',
                hint: 'Ej: Hospital ABC, Consultorio 5',
                controller: _locationController,
                icon: Icons.location_on_rounded,
              ),
            ),
            const SizedBox(height: 24),
            _buildAnimatedField(
              fieldIndex++,
              _buildDateField(isDarkMode),
            ),
          ],

          const SizedBox(height: 24),

          // ──── Hora (todos) ────
          _buildAnimatedField(
            fieldIndex++,
            _buildTimeField(isDarkMode),
          ),

          // ──── Frecuencia (solo Medicamento) ────
          if (_isMedication) ...[
            const SizedBox(height: 24),
            _buildAnimatedField(
              fieldIndex++,
              _buildFrequencySelector(isDarkMode),
            ),
          ],

          // ──── Rango de fechas (Medicamento y Actividad) ────
          if (_isMedication || _isActivity) ...[
            const SizedBox(height: 24),
            _buildAnimatedField(
              fieldIndex++,
              _buildDateRangeField(isDarkMode),
            ),
          ],

          const SizedBox(height: 24),

          // ──── Notas (todos) ────
          _buildAnimatedField(
            fieldIndex++,
            _buildTextField(
              label: 'Notas (opcional)',
              hint: _isMedication
                  ? 'Ej: Tomar con alimentos'
                  : _isAppointment
                      ? 'Ej: Llevar estudios de laboratorio'
                      : 'Ej: Llevar agua',
              controller: _descController,
              icon: Icons.notes_rounded,
              maxLines: 2,
            ),
          ),

          const SizedBox(height: 36),

          // ──── Guardar ────
          _buildAnimatedField(
            fieldIndex++,
            LargeButton(
              label: _saving
                  ? (_isEditMode ? 'Actualizando...' : 'Guardando...')
                  : (_isEditMode ? 'Actualizar' : 'Guardar'),
              icon: Icons.save_rounded,
              onPressed: _saving ? null : () => _saveEvent(),
              gradientColors: AppTheme.orangeGradient.colors,
              shadow: [
                BoxShadow(
                  color: AppTheme.accentOrange.withValues(alpha: 0.4),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
                ),
              ],
              height: 70,
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ─────────────────────── Sub-widgets ───────────────────────

  Widget _buildTypeSelector(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de evento',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(_eventTypes.length, (index) {
            final type = _eventTypes[index];
            final isSelected = _selectedType == index;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedType = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: EdgeInsets.only(
                    right: index < _eventTypes.length - 1 ? 10 : 0,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.accentOrange.withValues(alpha: 0.2)
                        : (isDarkMode
                              ? AppTheme.cardDark
                              : Theme.of(context).colorScheme.surface),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.accentOrange
                          : (isDarkMode
                                ? Colors.transparent
                                : AppTheme.borderLight),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        type['icon'] as IconData,
                        color: isSelected
                            ? AppTheme.accentOrange
                            : AppTheme.textMuted,
                        size: 30,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        type['label'] as String,
                        style: AppTheme.captionText.copyWith(
                          color: isSelected
                              ? AppTheme.accentOrange
                              : AppTheme.textMuted,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          style: Theme.of(context).textTheme.bodyLarge,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppTheme.accentOrange),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoField(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Foto del medicamento (opcional)',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _pickPhoto,
          child: _photoPath != null && File(_photoPath!).existsSync()
              ? Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        File(_photoPath!),
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => setState(() => _photoPath = null),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.alertRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Cambiar',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: isDarkMode
                        ? AppTheme.cardDark
                        : Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.accentOrange,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.camera_alt_rounded,
                        color: AppTheme.accentOrange,
                        size: 32,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Toca para agregar foto',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.accentOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildDateField(bool isDarkMode) {
    final dateFormat = DateFormat('d MMM yyyy', 'es');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fecha',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _pickDate,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? AppTheme.cardDark
                  : Theme.of(context).colorScheme.surface,
              borderRadius: AppTheme.inputRadius,
              border: isDarkMode
                  ? null
                  : Border.all(color: AppTheme.borderLight),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  color: AppTheme.accentOrange,
                  size: 28,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    dateFormat.format(_selectedDate),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDarkMode
                        ? Colors.white.withValues(alpha: 0.1)
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Cambiar',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isDarkMode ? Colors.white : Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeField(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hora',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _pickTime,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? AppTheme.cardDark
                  : Theme.of(context).colorScheme.surface,
              borderRadius: AppTheme.inputRadius,
              border: isDarkMode
                  ? null
                  : Border.all(color: AppTheme.borderLight),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  color: AppTheme.accentOrange,
                  size: 28,
                ),
                const SizedBox(width: 14),
                Text(
                  _selectedTime.format(context),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    fontSize: 28,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDarkMode
                        ? Colors.white.withValues(alpha: 0.1)
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Cambiar',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isDarkMode ? Colors.white : Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFrequencySelector(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Frecuencia',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _frequencies.map((freq) {
            final isSelected = _selectedFrequency == freq;
            return GestureDetector(
              onTap: () => setState(() => _selectedFrequency = freq),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: isSelected ? AppTheme.orangeGradient : null,
                  color: isSelected
                      ? null
                      : (isDarkMode
                            ? AppTheme.cardDark
                            : Theme.of(context).colorScheme.surface),
                  borderRadius: BorderRadius.circular(14),
                  border: isDarkMode || isSelected
                      ? null
                      : Border.all(color: AppTheme.borderLight),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.accentOrange.withValues(alpha: 0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  freq,
                  style: AppTheme.bodyMedium.copyWith(
                    color: isSelected ? Colors.white : AppTheme.textMuted,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDateRangeField(bool isDarkMode) {
    final dateFormat = DateFormat('d MMM', 'es');
    final hasRange = _startDate != null && _endDate != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Período (¿de qué día a qué día?)',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _pickDateRange,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? AppTheme.cardDark
                  : Theme.of(context).colorScheme.surface,
              borderRadius: AppTheme.inputRadius,
              border: isDarkMode
                  ? null
                  : Border.all(color: AppTheme.borderLight),
            ),
            child: hasRange
                ? Row(
                    children: [
                      const Icon(
                        Icons.date_range_rounded,
                        color: AppTheme.accentOrange,
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: _dateChip(
                            dateFormat.format(_startDate!), isDarkMode),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: AppTheme.accentOrange,
                          size: 20,
                        ),
                      ),
                      Flexible(
                        child: _dateChip(
                            dateFormat.format(_endDate!), isDarkMode),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.1)
                              : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Cambiar',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isDarkMode ? Colors.white : Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      const Icon(
                        Icons.date_range_rounded,
                        color: AppTheme.accentOrange,
                        size: 28,
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'Toca para seleccionar',
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textMuted,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _dateChip(String text, bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.accentOrange.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.accentOrange,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  // ──── Tema del calendario ────
  ThemeData _calendarTheme(bool isDarkMode) {
    final base = isDarkMode ? ThemeData.dark() : ThemeData.light();
    return base.copyWith(
      colorScheme: isDarkMode
          ? ColorScheme.dark(
              primary: AppTheme.accentOrange,
              onPrimary: Colors.white,
              surface: const Color(0xFF2D2D3A),
              onSurface: Colors.white,
            )
          : ColorScheme.light(
              primary: AppTheme.accentOrange,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.accentOrange,
        ),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 800),
        curve: Curves.elasticOut,
        builder: (context, value, child) {
          return Transform.scale(scale: value, child: child);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: AppTheme.orangeGradient,
                borderRadius: BorderRadius.circular(35),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentOrange.withValues(alpha: 0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 70,
              ),
            ),
            const SizedBox(height: 30),
            Text(
              '¡Guardado!',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: 30,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'El evento se agregó a Kuidia',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: LargeButton(
                label: 'Volver al inicio',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
