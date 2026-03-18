import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../config/theme.dart';
import '../models/event.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';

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
  String _selectedFrequency = 'Diario';
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  int _selectedType = 0;
  bool _saved = false;
  bool _saving = false;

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
      'color': const Color(0xFF5DADE2),
      'type': EventType.appointment,
    },
    {
      'icon': Icons.directions_walk_rounded,
      'label': 'Actividad',
      'color': const Color(0xFF2ECC71),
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

    // Pre-llenar si viene de OCR o edición
    if (widget.prefillEvent != null) {
      _nameController.text = widget.prefillEvent!.title;
      _doseController.text = widget.prefillEvent!.dose ?? '';
      _descController.text = widget.prefillEvent!.description ?? '';
      _selectedFrequency = widget.prefillEvent!.frequency ?? 'Diario';
      _selectedTime = TimeOfDay.fromDateTime(widget.prefillEvent!.dateTime);
      _selectedType = widget.prefillEvent!.type.index.clamp(0, _eventTypes.length - 1);
    }
  }

  @override
  void dispose() {
    _formController.dispose();
    _nameController.dispose();
    _doseController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _saveEvent() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, escribe un nombre'),
          backgroundColor: AppTheme.alertRed,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final now = DateTime.now();
    final dateTime = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    // Si la hora ya pasó hoy, programar para mañana
    final scheduledDate = dateTime.isBefore(now)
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
      dose: _doseController.text.trim().isEmpty
          ? null
          : _doseController.text.trim(),
      frequency: _selectedFrequency,
      imagePath: _isEditMode ? widget.prefillEvent!.imagePath : null,
    );

    if (_isEditMode) {
      // Editar: eliminar el viejo y agregar el actualizado
      await ref.read(eventsProvider.notifier).deleteEvent(widget.prefillEvent!.id);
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tipo de evento
          _buildAnimatedField(
            0,
            Column(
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
                                ? (type['color'] as Color).withValues(
                                    alpha: 0.2,
                                  )
                                : (isDarkMode
                                      ? AppTheme.cardDark
                                      : Theme.of(context).colorScheme.surface),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? type['color'] as Color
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
                                    ? type['color'] as Color
                                    : AppTheme.textMuted,
                                size: 30,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                type['label'] as String,
                                style: AppTheme.captionText.copyWith(
                                  color: isSelected
                                      ? type['color'] as Color
                                      : AppTheme.textMuted,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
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
            ),
          ),

          const SizedBox(height: 24),

          // Nombre
          _buildAnimatedField(
            1,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nombre',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nameController,
                  style: Theme.of(context).textTheme.bodyLarge,
                  decoration: InputDecoration(
                    hintText: 'Ej: Metformina 500mg',
                    prefixIcon: Icon(
                      _eventTypes[_selectedType]['icon'] as IconData,
                      color: _eventTypes[_selectedType]['color'] as Color,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Descripción
          _buildAnimatedField(
            2,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Descripción (opcional)',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descController,
                  style: Theme.of(context).textTheme.bodyLarge,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Ej: Tomar con alimentos',
                    prefixIcon: Icon(
                      Icons.notes_rounded,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Dosis
          _buildAnimatedField(
            3,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dosis',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _doseController,
                  style: Theme.of(context).textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    hintText: 'Ej: 1 tableta',
                    prefixIcon: Icon(
                      Icons.straighten_rounded,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Foto (opcional)
          _buildAnimatedField(
            4,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Foto (opcional)',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () {
                    // Logic to add photo would go here
                  },
                  child: Container(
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
                          'Toca para agregar',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppTheme.accentOrange,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Hora
          _buildAnimatedField(
            5,
            Column(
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
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: _selectedTime,
                      builder: (context, child) {
                        return Theme(
                          data: ThemeData.dark().copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: AppTheme.accentOrange,
                              surface: AppTheme.cardDark,
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (time != null) {
                      setState(() => _selectedTime = time);
                    }
                  },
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
                          style: Theme.of(
                            context,
                          ).textTheme.displayMedium?.copyWith(fontSize: 28),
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
                            border: Border.all(
                              color: isDarkMode
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.black.withValues(alpha: 0.1),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Cambiar',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: isDarkMode
                                      ? Colors.white
                                      : Colors.black,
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
            ),
          ),

          const SizedBox(height: 24),

          // Frecuencia
          _buildAnimatedField(
            6,
            Column(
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
                                    color: AppTheme.accentOrange.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          freq,
                          style: AppTheme.bodyMedium.copyWith(
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textMuted,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 36),

          // Guardar
          _buildAnimatedField(
            7,
            LargeButton(
              label: _saving
                  ? (_isEditMode ? 'Actualizando...' : 'Guardando...')
                  : (_isEditMode ? 'Actualizar' : 'Guardar'),
              icon: Icons.save_rounded,
              onPressed: _saving ? null : () => _saveEvent(),
              gradientColors: [
                AppTheme.confirmGreen,
                AppTheme.confirmGreenDark,
              ],
              shadow: AppTheme.glowGreen,
              height: 70,
            ),
          ),

          const SizedBox(height: 16),
        ],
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
                gradient: AppTheme.greenGradient,
                borderRadius: BorderRadius.circular(35),
                boxShadow: AppTheme.glowGreen,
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
