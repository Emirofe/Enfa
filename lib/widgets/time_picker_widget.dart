import 'package:flutter/material.dart';
import '../config/theme.dart';

/// Selector de hora intuitivo con ruedas de scroll.
/// Diseñado para adultos mayores: números grandes, fácil de usar.
class ScrollTimePicker extends StatefulWidget {
  final TimeOfDay initialTime;
  final ValueChanged<TimeOfDay> onTimeChanged;

  const ScrollTimePicker({
    super.key,
    required this.initialTime,
    required this.onTimeChanged,
  });

  @override
  State<ScrollTimePicker> createState() => _ScrollTimePickerState();

  /// Muestra el picker como bottom sheet y retorna la hora seleccionada.
  static Future<TimeOfDay?> show(
    BuildContext context, {
    required TimeOfDay initialTime,
  }) async {
    TimeOfDay selected = initialTime;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return showModalBottomSheet<TimeOfDay>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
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
              // Handle bar
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Text(
                'Selecciona la hora',
                style: Theme.of(ctx).textTheme.displayMedium?.copyWith(
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 220,
                child: ScrollTimePicker(
                  initialTime: initialTime,
                  onTimeChanged: (t) => selected = t,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.1)
                              : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Cancelar',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: isDarkMode ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, selected),
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: AppTheme.orangeGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accentOrange.withValues(
                                alpha: 0.4,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Aceptar',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScrollTimePickerState extends State<ScrollTimePicker> {
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late FixedExtentScrollController _periodController;

  int _selectedHour = 0; // index 0-11 => display 1-12
  int _selectedMinute = 0; // index 0-11 => display 00,05,...,55
  int _selectedPeriod = 0; // 0 = AM, 1 = PM

  static const int _minuteStep = 5;
  static const int _minuteCount = 12; // 60 / 5

  @override
  void initState() {
    super.initState();
    final t = widget.initialTime;

    // Convert 24h to 12h
    int displayHour = t.hour % 12;
    if (displayHour == 0) displayHour = 12;
    _selectedHour = displayHour - 1; // 0-indexed

    // Round minute to nearest 5
    _selectedMinute = (t.minute / _minuteStep).round().clamp(0, _minuteCount - 1);

    _selectedPeriod = t.hour >= 12 ? 1 : 0;

    _hourController = FixedExtentScrollController(initialItem: _selectedHour);
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );
    _periodController = FixedExtentScrollController(
      initialItem: _selectedPeriod,
    );
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  void _notifyChange() {
    int hour24 = _selectedHour + 1; // 1-12
    if (_selectedPeriod == 0) {
      // AM
      if (hour24 == 12) hour24 = 0;
    } else {
      // PM
      if (hour24 != 12) hour24 += 12;
    }
    final minute = _selectedMinute * _minuteStep;
    widget.onTimeChanged(TimeOfDay(hour: hour24, minute: minute));
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Horas
        _buildWheel(
          controller: _hourController,
          itemCount: 12,
          labelBuilder: (i) => '${i + 1}',
          onChanged: (i) {
            _selectedHour = i;
            _notifyChange();
          },
          isDarkMode: isDarkMode,
          width: 80,
        ),

        // Separador
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            ':',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w700,
              color: isDarkMode ? AppTheme.textLight : AppTheme.textMainLight,
            ),
          ),
        ),

        // Minutos
        _buildWheel(
          controller: _minuteController,
          itemCount: _minuteCount,
          labelBuilder: (i) => '${(i * _minuteStep).toString().padLeft(2, '0')}',
          onChanged: (i) {
            _selectedMinute = i;
            _notifyChange();
          },
          isDarkMode: isDarkMode,
          width: 80,
        ),

        const SizedBox(width: 12),

        // AM / PM
        _buildWheel(
          controller: _periodController,
          itemCount: 2,
          labelBuilder: (i) => i == 0 ? 'AM' : 'PM',
          onChanged: (i) {
            _selectedPeriod = i;
            _notifyChange();
          },
          isDarkMode: isDarkMode,
          width: 70,
        ),
      ],
    );
  }

  Widget _buildWheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required String Function(int) labelBuilder,
    required ValueChanged<int> onChanged,
    required bool isDarkMode,
    required double width,
  }) {
    return SizedBox(
      width: width,
      height: 200,
      child: Stack(
        children: [
          // Highlight band for selected item
          Center(
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.accentOrange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          // Wheel
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 56,
            perspective: 0.003,
            diameterRatio: 1.6,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onChanged,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: itemCount,
              builder: (context, index) {
                return Center(
                  child: AnimatedBuilder(
                    animation: controller,
                    builder: (context, child) {
                      final selected = controller.hasClients
                          ? controller.selectedItem == index
                          : (controller.initialItem == index);
                      return Text(
                        labelBuilder(index),
                        style: TextStyle(
                          fontSize: selected ? 32 : 22,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w400,
                          color: selected
                              ? AppTheme.accentOrange
                              : (isDarkMode
                                  ? AppTheme.textMuted
                                  : AppTheme.textMutedLight),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
