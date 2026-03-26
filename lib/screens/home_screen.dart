import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/event.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';

import '../widgets/month_calendar_widget.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _headerController;
  late Animation<double> _headerSlide;
  late Animation<double> _headerFade;
  OverlayEntry? _guideOverlayEntry;
  int _guideStep = 0;
  final _calendarKey = GlobalKey();
  final _helpKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _headerController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();

    _headerSlide = Tween<double>(begin: -30, end: 0).animate(
      CurvedAnimation(parent: _headerController, curve: Curves.easeOut),
    );
    _headerFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _headerController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeIn),
      ),
    );

    // Verificar si despr se debe mostrar la guía
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = ref.read(settingsProvider).valueOrNull;
      if (settings != null &&
          settings.onboardingCompleted &&
          !settings.homeGuideShown) {
        ref.read(settingsProvider.notifier).setHomeGuideShown(true);
        _showGuideStep();
      }
    });
  }

  @override
  void dispose() {
    _headerController.dispose();
    _guideOverlayEntry?.remove();
    _guideOverlayEntry?.dispose();
    super.dispose();
  }

  // Todos los tipos usan naranja
  Color _colorForType(EventType type) {
    return AppTheme.accentOrange;
  }

  IconData _iconForType(EventType type) {
    switch (type) {
      case EventType.medication:
        return Icons.medication_rounded;
      case EventType.appointment:
        return Icons.local_hospital_rounded;
      case EventType.activity:
        return Icons.directions_walk_rounded;
      case EventType.other:
        return Icons.event_rounded;
    }
  }

  String _subtitleForEvent(AgendaEvent event) {
    switch (event.type) {
      case EventType.medication:
        final parts = <String>[];
        if (event.dose != null) parts.add(event.dose!);
        if (event.frequency != null) parts.add(event.frequency!);

        // Calcular duración si tiene fechas
        if (event.startDate != null && event.endDate != null) {
          final diff = event.endDate!.difference(event.startDate!).inDays + 1;
          parts.add('$diff días');
        } else {
          parts.add('De uso continuo');
        }

        return parts.join(' · ');
      case EventType.appointment:
        return event.location ?? event.description ?? 'Cita médica';
      case EventType.activity:
        return event.description ?? 'Actividad';
      case EventType.other:
        return event.description ?? '';
    }
  }

  // ──── Calendario completo ────
  Future<void> _openFullCalendar() async {
    final selectedDate = ref.read(selectedDateProvider);
    final picked = await MonthCalendarPicker.show(
      context,
      initialDate: selectedDate,
    );
    if (picked != null) {
      ref.read(selectedDateProvider.notifier).state = picked;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final dayEvents = ref.watch(dayEventsProvider);
    final eventsAsync = ref.watch(eventsProvider);
    final now = DateTime.now();

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          Container(
            decoration: isDarkMode
                ? const BoxDecoration(gradient: AppTheme.primaryGradient)
                : BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                  ),
            child: SafeArea(
              bottom: false,
              // Vista principal
              child: Column(
                children: [
                  // Header animado
                  AnimatedBuilder(
                    animation: _headerController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _headerFade.value,
                        child: Transform.translate(
                          offset: Offset(0, _headerSlide.value),
                          child: child,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
                      child: Row(
                        children: [
                          // Calendario ícono — toca para ver mes completo
                          GestureDetector(
                            key: _calendarKey,
                            onTap: _openFullCalendar,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                gradient: AppTheme.orangeGradient,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.accentOrange.withValues(
                                      alpha: 0.4,
                                    ),
                                    blurRadius: 15,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.calendar_month_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: GestureDetector(
                              onTap: _openFullCalendar,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kuidia',
                                    style: Theme.of(context)
                                        .textTheme
                                        .displayMedium
                                        ?.copyWith(fontSize: 28),
                                  ),
                                  Text(
                                    DateFormat('EEEE d MMMM', 'es').format(now),
                                    style: AppTheme.captionText.copyWith(
                                      color: isDarkMode
                                          ? AppTheme.textMuted
                                          : AppTheme.textMutedLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Botón de ayuda
                          GestureDetector(
                            key: _helpKey,
                            onTap: () => _showHelpSheet(context, isDarkMode),
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.help_outline_rounded,
                                  color: isDarkMode
                                      ? AppTheme.textLight
                                      : AppTheme.textMutedLight,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Selector de días
                  SizedBox(
                    height: 110,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: 7,
                      itemBuilder: (context, index) {
                        final day = DateTime(
                          now.year,
                          now.month,
                          now.day - now.weekday + 1 + index,
                        );
                        final isSelected =
                            day.year == selectedDate.year &&
                            day.month == selectedDate.month &&
                            day.day == selectedDate.day;

                        final hasEvents = eventsAsync.when(
                          data: (events) => events.any((e) {
                            final matchesExact =
                                e.dateTime.year == day.year &&
                                e.dateTime.month == day.month &&
                                e.dateTime.day == day.day;
                            if (matchesExact) return true;
                            if (e.startDate != null && e.endDate != null) {
                              final d = DateTime(day.year, day.month, day.day);
                              final s = DateTime(
                                e.startDate!.year,
                                e.startDate!.month,
                                e.startDate!.day,
                              );
                              final en = DateTime(
                                e.endDate!.year,
                                e.endDate!.month,
                                e.endDate!.day,
                              );
                              return !d.isBefore(s) && !d.isAfter(en);
                            }
                            return false;
                          }),
                          loading: () => false,
                          error: (_, _) => false,
                        );

                        return GestureDetector(
                          onTap: () =>
                              ref.read(selectedDateProvider.notifier).state =
                                  day,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 60,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? AppTheme.orangeGradient
                                  : null,
                              color: isSelected
                                  ? null
                                  : Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppTheme.accentOrange.withValues(
                                          alpha: 0.4,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  DateFormat(
                                    'EEE',
                                    'es',
                                  ).format(day).toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.85)
                                        : (isDarkMode
                                              ? AppTheme.textMuted
                                              : AppTheme.textMutedLight),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : Theme.of(
                                                context,
                                              ).textTheme.bodyLarge?.color ??
                                              AppTheme.textWhite,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (hasEvents)
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white
                                          : AppTheme.accentOrange,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                else
                                  const SizedBox(height: 7),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Título del día
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('EEEE d', 'es').format(selectedDate),
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentOrange.withValues(
                              alpha: 0.15,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${dayEvents.length} evento${dayEvents.length == 1 ? '' : 's'}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: AppTheme.accentOrange,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Lista de eventos
                  Expanded(
                    child: eventsAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accentOrange,
                        ),
                      ),
                      error: (e, _) => Center(child: Text('Error: $e')),
                      data: (_) {
                        if (dayEvents.isEmpty) {
                          return _emptyState();
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.only(bottom: 120),
                          itemCount: dayEvents.length,
                          itemBuilder: (context, index) {
                            final event = dayEvents[index];
                            final color = _colorForType(event.type);
                            final icon = _iconForType(event.type);

                            return EventTile(
                              title: event.title,
                              subtitle: _subtitleForEvent(event),
                              time: DateFormat('h:mm a').format(event.dateTime),
                              icon: icon,
                              color: color,
                              isCompleted: event.isCompleted,
                              onComplete: () {
                                ref
                                    .read(eventsProvider.notifier)
                                    .markCompleted(
                                      event.id,
                                      !event.isCompleted,
                                    );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_available_rounded,
            size: 80,
            color:
                (Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.textMuted
                        : AppTheme.textMutedLight)
                    .withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),
          Text(
            'Sin eventos para este día',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color:
                  (Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.textMuted
                          : AppTheme.textMutedLight)
                      .withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Toca + para agregar uno',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color:
                  (Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.textMuted
                          : AppTheme.textMutedLight)
                      .withValues(alpha: 0.3),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  void _showGuideStep() {
    _guideOverlayEntry?.remove();
    _guideOverlayEntry = OverlayEntry(
      builder: (context) => _buildGuideOverlay(context),
    );
    Overlay.of(context).insert(_guideOverlayEntry!);
  }

  void _nextGuideStep() {
    // 4 steps total
    if (_guideStep == 3) {
      _guideOverlayEntry?.remove();
      _guideOverlayEntry = null;
    } else {
      _guideStep++;
      _guideOverlayEntry?.markNeedsBuild();
    }
  }

  // ──── Guía de bienvenida interactiva ────
  Widget _buildGuideOverlay(BuildContext context) {
    final steps = [
      {
        'icon': Icons.add_rounded,
        'title': 'Botón +',
        'desc':
            'Toca el botón naranja de abajo para agregar medicamentos, citas o actividades de forma manual.',
      },
      {
        'icon': Icons.calendar_month_rounded,
        'title': 'Calendario',
        'desc':
            'Toca el ícono del calendario o el nombre "Kuidia" arriba para ver todos los días del mes y elegir uno.',
      },
      {
        'icon': Icons.help_outline_rounded,
        'title': 'Ayuda (?)',
        'desc':
            'Si tienes dudas, toca el signo de interrogación arriba a la derecha para ver la guía completa.',
      },
      {
        'icon': Icons.edit_note_rounded,
        'title': 'Editar',
        'desc':
            'Toca "Editar" en la barra de abajo para modificar o borrar tus medicamentos y citas.',
      },
    ];

    final step = steps[_guideStep];
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final isLast = _guideStep == steps.length - 1;

    return GestureDetector(
      onTap: _nextGuideStep,
      child: Container(
        color: Colors.black.withValues(alpha: 0.75),
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            Center(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_guideStep),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.scale(
                      scale: 0.9 + (0.1 * value),
                      child: child,
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: isDarkMode ? AppTheme.cardDark : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.accentOrange.withValues(alpha: 0.3),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Paso indicador
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(steps.length, (i) {
                          return Container(
                            width: i == _guideStep ? 24 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i == _guideStep
                                  ? AppTheme.accentOrange
                                  : AppTheme.accentOrange.withValues(
                                      alpha: 0.2,
                                    ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppTheme.accentOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Icon(
                          step['icon'] as IconData,
                          color: AppTheme.accentOrange,
                          size: 42,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        step['title'] as String,
                        style: Theme.of(
                          context,
                        ).textTheme.displayMedium?.copyWith(fontSize: 24),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        step['desc'] as String,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 16,
                          height: 1.5,
                          color: isDarkMode
                              ? AppTheme.textMuted
                              : AppTheme.textMutedLight,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: AppTheme.orangeGradient,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Material(
                          color: Colors.transparent,
                          child: Text(
                            isLast ? '¡Entendido!' : 'Siguiente',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_guideStep == 0)
              Positioned(
                bottom:
                    MediaQuery.of(context).padding.bottom +
                    55, // 85 relative to absolute bottom - 30
                left: MediaQuery.of(context).size.width / 2 - 30,
                child: const _RipplePulse(),
              ),
            if (_guideStep == 1)
              Builder(
                builder: (context) {
                  final box =
                      _calendarKey.currentContext?.findRenderObject()
                          as RenderBox?;
                  final pos = box?.localToGlobal(Offset.zero) ?? Offset.zero;
                  return Positioned(
                    top: pos.dy + (box?.size.height ?? 50) / 2 - 30,
                    left: pos.dx + (box?.size.width ?? 50) / 2 - 30,
                    child: const _RipplePulse(),
                  );
                },
              ),
            if (_guideStep == 2)
              Builder(
                builder: (context) {
                  final box =
                      _helpKey.currentContext?.findRenderObject() as RenderBox?;
                  final pos = box?.localToGlobal(Offset.zero) ?? Offset.zero;
                  return Positioned(
                    top: pos.dy + (box?.size.height ?? 46) / 2 - 30,
                    left: pos.dx + (box?.size.width ?? 46) / 2 - 30,
                    child: const _RipplePulse(),
                  );
                },
              ),
            if (_guideStep == 3)
              Positioned(
                bottom:
                    MediaQuery.of(context).padding.bottom +
                    12.5, // 42.5 absolute relative to bottom - 30
                right: MediaQuery.of(context).size.width * 0.22,
                child: const _RipplePulse(),
              ),
          ],
        ),
      ),
    );
  }

  void _showHelpSheet(BuildContext context, bool isDarkMode) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          decoration: BoxDecoration(
            color: isDarkMode ? AppTheme.cardDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: AppTheme.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '¿Cómo usar Kuidia?',
                style: Theme.of(
                  context,
                ).textTheme.displayMedium?.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 20),
              _helpItem(
                context,
                Icons.add_circle_rounded,
                AppTheme.accentOrange,
                'Botón  +  (abajo)',
                'Toca el botón naranja para agregar medicamentos, citas o actividades manualmente.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.calendar_month_rounded,
                AppTheme.accentOrange,
                'Calendario (arriba)',
                'Toca el ícono del calendario o "Kuidia" para ver todos los días del mes.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.camera_alt_rounded,
                AppTheme.accentOrange,
                'Escanear Receta',
                'Toma una foto de tu receta y los medicamentos se agregan solos.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.settings_rounded,
                AppTheme.accentOrange,
                'Ajustes',
                'Cambia el tamaño del texto, el modo oscuro y más.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.edit_note_rounded,
                AppTheme.accentOrange,
                'Editar',
                'Toca "Editar" en la barra de abajo para modificar o borrar tus eventos de forma segura.',
                isDarkMode,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _helpItem(
    BuildContext context,
    IconData icon,
    Color color,
    String title,
    String description,
    bool isDarkMode,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.displaySmall?.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isDarkMode
                        ? AppTheme.textMuted
                        : AppTheme.textMutedLight,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RipplePulse extends StatefulWidget {
  const _RipplePulse();

  @override
  State<_RipplePulse> createState() => _RipplePulseState();
}

class _RipplePulseState extends State<_RipplePulse>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Pulso de opacidad: brilla fuerte → se apaga → brilla
    final pulse = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        return Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.accentOrange.withValues(alpha: pulse.value),
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.accentOrange.withValues(
                  alpha: pulse.value * 0.6,
                ),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
        );
      },
    );
  }
}
