import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';

/// Calendario mensual intuitivo para adultos mayores.
/// Muestra un mes completo con números grandes y navegación simple.
class MonthCalendarPicker {
  /// Muestra el calendario como un bottom sheet y devuelve la fecha seleccionada.
  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _CalendarSheet(
        initialDate: initialDate,
        firstDate: firstDate ?? DateTime.now().subtract(const Duration(days: 365)),
        lastDate: lastDate ?? DateTime.now().add(const Duration(days: 365)),
        isDarkMode: isDarkMode,
      ),
    );
  }
}

/// Calendario de rango de fechas para seleccionar período "de qué día a qué día".
class MonthCalendarRangePicker {
  static Future<DateTimeRange?> show(
    BuildContext context, {
    DateTime? initialStart,
    DateTime? initialEnd,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<DateTimeRange>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _RangeCalendarSheet(
        initialStart: initialStart,
        initialEnd: initialEnd,
        isDarkMode: isDarkMode,
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Calendario de selección de UN día
// ═══════════════════════════════════════════
class _CalendarSheet extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool isDarkMode;

  const _CalendarSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.isDarkMode,
  });

  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _displayedMonth = DateTime(widget.initialDate.year, widget.initialDate.month);
    _selectedDate = widget.initialDate;
  }

  void _previousMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1);
    });
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  bool _isSelected(DateTime date) {
    return date.year == _selectedDate.year &&
        date.month == _selectedDate.month &&
        date.day == _selectedDate.day;
  }

  @override
  Widget build(BuildContext context) {
    return _CalendarBase(
      isDarkMode: widget.isDarkMode,
      displayedMonth: _displayedMonth,
      onPrevious: _previousMonth,
      onNext: _nextMonth,
      dayBuilder: (date) {
        final isToday = _isToday(date);
        final isSelected = _isSelected(date);
        return GestureDetector(
          onTap: () => setState(() => _selectedDate = date),
          child: _DayCell(
            day: date.day,
            isDarkMode: widget.isDarkMode,
            isSelected: isSelected,
            isToday: isToday,
          ),
        );
      },
      bottomButtons: Row(
        children: [
          Expanded(
            child: _SecondaryButton(
              label: 'Cancelar',
              isDarkMode: widget.isDarkMode,
              onTap: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _PrimaryButton(
              label: 'Ver día',
              onTap: () => Navigator.pop(context, _selectedDate),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Calendario de selección de RANGO
// ═══════════════════════════════════════════
class _RangeCalendarSheet extends StatefulWidget {
  final DateTime? initialStart;
  final DateTime? initialEnd;
  final bool isDarkMode;

  const _RangeCalendarSheet({
    this.initialStart,
    this.initialEnd,
    required this.isDarkMode,
  });

  @override
  State<_RangeCalendarSheet> createState() => _RangeCalendarSheetState();
}

class _RangeCalendarSheetState extends State<_RangeCalendarSheet> {
  late DateTime _displayedMonth;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month);
    _startDate = widget.initialStart;
    _endDate = widget.initialEnd;
  }

  void _previousMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1);
    });
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  void _onDayTap(DateTime date) {
    setState(() {
      if (_startDate == null || (_startDate != null && _endDate != null)) {
        // Primer toque o reiniciar
        _startDate = date;
        _endDate = null;
      } else {
        // Segundo toque
        if (date.isBefore(_startDate!)) {
          _endDate = _startDate;
          _startDate = date;
        } else {
          _endDate = date;
        }
      }
    });
  }

  bool _isStart(DateTime date) {
    if (_startDate == null) return false;
    return date.year == _startDate!.year &&
        date.month == _startDate!.month &&
        date.day == _startDate!.day;
  }

  bool _isEnd(DateTime date) {
    if (_endDate == null) return false;
    return date.year == _endDate!.year &&
        date.month == _endDate!.month &&
        date.day == _endDate!.day;
  }

  bool _isInRange(DateTime date) {
    if (_startDate == null || _endDate == null) return false;
    final d = DateTime(date.year, date.month, date.day);
    final s = DateTime(_startDate!.year, _startDate!.month, _startDate!.day);
    final e = DateTime(_endDate!.year, _endDate!.month, _endDate!.day);
    return d.isAfter(s) && d.isBefore(e);
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('d MMM', 'es');
    final hasRange = _startDate != null && _endDate != null;

    return _CalendarBase(
      isDarkMode: widget.isDarkMode,
      displayedMonth: _displayedMonth,
      onPrevious: _previousMonth,
      onNext: _nextMonth,
      headerExtra: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                _startDate == null
                    ? 'Toca el día de inicio y luego el dia final.\nSi es permanente, elige el día inicial y toca "Uso Continuo" abajo.'
                    : _endDate == null
                        ? 'Ahora toca el día final o elige "Uso Continuo".'
                        : _endDate!.year == 2099
                            ? '${dateFormat.format(_startDate!)} → Permanente'
                            : '${dateFormat.format(_startDate!)} → ${dateFormat.format(_endDate!)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: _startDate != null
                      ? AppTheme.accentOrange
                      : (widget.isDarkMode ? AppTheme.textMuted : AppTheme.textMutedLight),
                ),
              ),
            ),
          ],
        ),
      ),
      dayBuilder: (date) {
        final isToday = _isToday(date);
        final isStart = _isStart(date);
        final isEnd = _isEnd(date);
        final isInRange = _isInRange(date);
        final isSelected = isStart || isEnd;

        return GestureDetector(
          onTap: () => _onDayTap(date),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.accentOrange
                  : isInRange
                      ? AppTheme.accentOrange.withValues(alpha: 0.18)
                      : isToday
                          ? AppTheme.accentOrange.withValues(alpha: 0.10)
                          : Colors.transparent,
              borderRadius: isStart && isEnd
                  ? BorderRadius.circular(14)
                  : isStart
                      ? const BorderRadius.horizontal(left: Radius.circular(14))
                      : isEnd
                          ? const BorderRadius.horizontal(right: Radius.circular(14))
                          : isInRange
                              ? BorderRadius.zero
                              : BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : isToday
                        ? AppTheme.accentOrange
                        : (widget.isDarkMode ? Colors.white : Colors.black),
              ),
            ),
          ),
        );
      },
      bottomButtons: Column(
        children: [
          if (_startDate != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: () {
                    // Si se marca permanente, el end date es en el año 2099
                    Navigator.pop(
                      context,
                      DateTimeRange(
                        start: _startDate!,
                        end: DateTime(2099, 12, 31),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.accentOrange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.accentOrange, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.all_inclusive_rounded, color: AppTheme.accentOrange),
                        const SizedBox(width: 8),
                        Text(
                          'Uso continuo (Permanente)',
                          style: const TextStyle(
                            color: AppTheme.accentOrange,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _SecondaryButton(
                  label: 'Cancelar',
                  isDarkMode: widget.isDarkMode,
                  onTap: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PrimaryButton(
                  label: 'Aceptar',
                  enabled: hasRange,
                  onTap: hasRange
                      ? () => Navigator.pop(
                          context, DateTimeRange(start: _startDate!, end: _endDate!))
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Componentes compartidos
// ═══════════════════════════════════════════
class _CalendarBase extends StatelessWidget {
  final bool isDarkMode;
  final DateTime displayedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Widget Function(DateTime date) dayBuilder;
  final Widget bottomButtons;
  final Widget? headerExtra;

  const _CalendarBase({
    required this.isDarkMode,
    required this.displayedMonth,
    required this.onPrevious,
    required this.onNext,
    required this.dayBuilder,
    required this.bottomButtons,
    this.headerExtra,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDarkMode ? AppTheme.cardDark : Colors.white;
    final monthName = DateFormat('MMMM yyyy', 'es').format(displayedMonth);
    final dayNames = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

    final firstDayOfMonth = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final lastDayOfMonth = DateTime(displayedMonth.year, displayedMonth.month + 1, 0);
    final startWeekday = firstDayOfMonth.weekday;
    final daysInMonth = lastDayOfMonth.day;
    final totalCells = ((startWeekday - 1) + daysInMonth + 6) ~/ 7 * 7;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppTheme.textMuted.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Navegación de mes
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left_rounded, size: 36),
                color: AppTheme.accentOrange,
              ),
              Text(
                '${monthName[0].toUpperCase()}${monthName.substring(1)}',
                style: Theme.of(context)
                    .textTheme
                    .displayMedium
                    ?.copyWith(fontSize: 22),
              ),
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right_rounded, size: 36),
                color: AppTheme.accentOrange,
              ),
            ],
          ),

          const SizedBox(height: 8),

          ?headerExtra,

          // Nombres de días
          Row(
            children: dayNames.map((name) {
              return Expanded(
                child: Center(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDarkMode ? AppTheme.textMuted : AppTheme.textMutedLight,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 8),

          // Grilla de días
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1,
              mainAxisSpacing: 4,
              crossAxisSpacing: 0,
            ),
            itemCount: totalCells,
            itemBuilder: (context, index) {
              final dayIndex = index - (startWeekday - 1) + 1;
              if (dayIndex < 1 || dayIndex > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date = DateTime(displayedMonth.year, displayedMonth.month, dayIndex);
              return dayBuilder(date);
            },
          ),

          const SizedBox(height: 16),

          // Botones
          bottomButtons,
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final bool isDarkMode;
  final bool isSelected;
  final bool isToday;

  const _DayCell({
    required this.day,
    required this.isDarkMode,
    this.isSelected = false,
    this.isToday = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected
            ? AppTheme.accentOrange
            : isToday
                ? AppTheme.accentOrange.withValues(alpha: 0.15)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Text(
        '$day',
        style: TextStyle(
          fontSize: 18,
          fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
          color: isSelected
              ? Colors.white
              : isToday
                  ? AppTheme.accentOrange
                  : (isDarkMode ? Colors.white : Colors.black),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool enabled;

  const _PrimaryButton({required this.label, this.onTap, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1.0 : 0.4,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: AppTheme.orangeGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppTheme.accentOrange.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final String label;
  final bool isDarkMode;
  final VoidCallback? onTap;

  const _SecondaryButton({
    required this.label,
    required this.isDarkMode,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: isDarkMode
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
}
