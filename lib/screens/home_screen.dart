import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/event.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';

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
  }

  @override
  void dispose() {
    _headerController.dispose();
    super.dispose();
  }

  Color _colorForType(EventType type) {
    switch (type) {
      case EventType.medication:
        return AppTheme.accentOrange;
      case EventType.appointment:
        return const Color(0xFF5DADE2);
      case EventType.activity:
        return AppTheme.confirmGreen;
      case EventType.other:
        return AppTheme.textMuted;
    }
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

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final dayEvents = ref.watch(dayEventsProvider);
    final eventsAsync = ref.watch(eventsProvider);
    final now = DateTime.now();

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Container(
        decoration: isDarkMode
            ? const BoxDecoration(gradient: AppTheme.primaryGradient)
            : BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
        child: SafeArea(
          bottom: false,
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
                      Container(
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
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kuidia',
                              style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 28),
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
                      // Botón de ayuda
                      GestureDetector(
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

                    // Verificar si tiene eventos
                    final hasEvents = eventsAsync.when(
                      data: (events) => events.any(
                        (e) =>
                            e.dateTime.year == day.year &&
                            e.dateTime.month == day.month &&
                            e.dateTime.day == day.day,
                      ),
                      loading: () => false,
                      error: (_, __) => false,
                    );

                    return GestureDetector(
                      onTap: () =>
                          ref.read(selectedDateProvider.notifier).state = day,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 60,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppTheme.orangeGradient : null,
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
                              DateFormat('EEE', 'es').format(day).toUpperCase(),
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
                        color: AppTheme.accentOrange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${dayEvents.length} evento${dayEvents.length == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

                        return Dismissible(
                          key: Key(event.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            margin: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.alertRed.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.delete_rounded,
                              color: AppTheme.alertRed,
                              size: 28,
                            ),
                          ),
                          onDismissed: (_) {
                            ref
                                .read(eventsProvider.notifier)
                                .deleteEvent(event.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${event.title} eliminado'),
                                action: SnackBarAction(
                                  label: 'Deshacer',
                                  onPressed: () {
                                    ref
                                        .read(eventsProvider.notifier)
                                        .addEvent(event);
                                  },
                                ),
                              ),
                            );
                          },
                          child: GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                '/add',
                                arguments: event,
                              );
                            },
                            child: EventTile(
                              title: event.title,
                              subtitle: [
                                if (event.dose != null) event.dose!,
                                if (event.frequency != null) event.frequency!,
                              ].join(' · '),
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
                            ),
                          ),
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
            color: (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.textMuted
                    : AppTheme.textMutedLight)
                .withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),
          Text(
            'Sin eventos para este día',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: (Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.textMuted
                      : AppTheme.textMutedLight)
                  .withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Toca + para agregar uno',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: (Theme.of(context).brightness == Brightness.dark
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
              // Handle bar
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
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      fontSize: 22,
                    ),
              ),
              const SizedBox(height: 20),
              _helpItem(
                context,
                Icons.calendar_month_rounded,
                AppTheme.accentOrange,
                'Inicio',
                'Aquí ves tus medicamentos del día.\nToca uno para cambiarlo.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.camera_alt_rounded,
                AppTheme.confirmGreen,
                'Escanear Receta',
                'Toma una foto de tu receta y los medicamentos se agregan solos.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.settings_rounded,
                const Color(0xFF5DADE2),
                'Ajustes',
                'Cambia el tamaño del texto, el modo oscuro y más.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.edit_rounded,
                const Color(0xFFE67E22),
                'Editar',
                'Toca cualquier medicamento de la lista para cambiarlo.',
                isDarkMode,
              ),
              _helpItem(
                context,
                Icons.swipe_left_rounded,
                AppTheme.alertRed,
                'Eliminar',
                'Desliza un medicamento hacia la izquierda para borrarlo.',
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
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 16,
                      ),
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
