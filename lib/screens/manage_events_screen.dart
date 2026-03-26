import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/event.dart';
import '../providers/providers.dart';

class ManageEventsScreen extends ConsumerWidget {
  const ManageEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final eventsAsync = ref.watch(eventsProvider);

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
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Editar',
                      style: Theme.of(
                        context,
                      ).textTheme.displayMedium?.copyWith(fontSize: 24),
                    ),
                    Text(
                      'Modifica o borra tus eventos',
                      style: AppTheme.captionText.copyWith(
                        color: isDarkMode
                            ? const Color.fromARGB(255, 0, 0, 0)
                            : const Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Event list
              Expanded(
                child: eventsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.accentOrange,
                    ),
                  ),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (events) {
                    if (events.isEmpty) {
                      return _emptyState(context, isDarkMode);
                    }

                    // Group by type
                    final meds = events
                        .where((e) => e.type == EventType.medication)
                        .toList();
                    final appts = events
                        .where((e) => e.type == EventType.appointment)
                        .toList();
                    final acts = events
                        .where(
                          (e) =>
                              e.type == EventType.activity ||
                              e.type == EventType.other,
                        )
                        .toList();

                    return ListView(
                      padding: const EdgeInsets.only(bottom: 120),
                      children: [
                        if (meds.isNotEmpty) ...[
                          _sectionHeader(context, 'Medicamentos', isDarkMode),
                          ...meds.map(
                            (e) => _eventTile(context, ref, e, isDarkMode),
                          ),
                        ],
                        if (appts.isNotEmpty) ...[
                          _sectionHeader(context, ' Citas Médicas', isDarkMode),
                          ...appts.map(
                            (e) => _eventTile(context, ref, e, isDarkMode),
                          ),
                        ],
                        if (acts.isNotEmpty) ...[
                          _sectionHeader(context, ' Actividades', isDarkMode),
                          ...acts.map(
                            (e) => _eventTile(context, ref, e, isDarkMode),
                          ),
                        ],
                      ],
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

  Widget _sectionHeader(BuildContext context, String title, bool isDarkMode) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 18),
      ),
    );
  }

  Widget _eventTile(
    BuildContext context,
    WidgetRef ref,
    AgendaEvent event,
    bool isDarkMode,
  ) {
    IconData icon;
    switch (event.type) {
      case EventType.medication:
        icon = Icons.medication_rounded;
      case EventType.appointment:
        icon = Icons.local_hospital_rounded;
      case EventType.activity:
        icon = Icons.directions_walk_rounded;
      case EventType.other:
        icon = Icons.event_rounded;
    }

    String subtitle = '';
    if (event.dose != null) subtitle += event.dose!;
    if (event.frequency != null) {
      if (subtitle.isNotEmpty) subtitle += ' · ';
      subtitle += event.frequency!;
    }
    if (subtitle.isEmpty) {
      subtitle = DateFormat('h:mm a').format(event.dateTime);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDarkMode
              ? Colors.white.withValues(alpha: 0.06)
              : AppTheme.borderLight,
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.accentOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.accentOrange, size: 26),
          ),
          const SizedBox(width: 12),

          // Title + subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: Theme.of(
                    context,
                  ).textTheme.displaySmall?.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTheme.captionText.copyWith(
                    color: isDarkMode
                        ? AppTheme.textMuted
                        : AppTheme.textMutedLight,
                  ),
                ),
              ],
            ),
          ),

          // Action buttons row
          Column(
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.pushNamed(context, '/add', arguments: event);
                },
                child: Container(
                  width: 90,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.accentOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Modificar',
                    style: TextStyle(
                      color: AppTheme.accentOrange,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => _confirmDelete(context, ref, event, isDarkMode),
                child: Container(
                  width: 90,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.alertRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Borrar',
                    style: TextStyle(
                      color: AppTheme.alertRed,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AgendaEvent event,
    bool isDarkMode,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: isDarkMode ? AppTheme.cardDark : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.warning_rounded,
                color: AppTheme.alertRed,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '¿Eliminar evento?',
                  style: Theme.of(
                    context,
                  ).textTheme.displaySmall?.copyWith(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Text(
            '¿Deseas eliminar "${event.title}"?\nEsta acción no se puede deshacer.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              height: 1.5,
              color: isDarkMode ? AppTheme.textMuted : AppTheme.textMutedLight,
            ),
          ),
          actions: [
            // Cancelar
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: isDarkMode
                      ? AppTheme.textLight
                      : AppTheme.textMainLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            // Eliminar
            ElevatedButton(
              onPressed: () {
                ref.read(eventsProvider.notifier).deleteEvent(event.id);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('"${event.title}" eliminado'),
                    backgroundColor: AppTheme.alertRed,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 1),
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.alertRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Sí, eliminar',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _emptyState(BuildContext context, bool isDarkMode) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_available_rounded,
            size: 80,
            color: (isDarkMode ? AppTheme.textMuted : AppTheme.textMutedLight)
                .withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),
          Text(
            'No tienes eventos aún',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: (isDarkMode ? AppTheme.textMuted : AppTheme.textMutedLight)
                  .withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Toca + para agregar uno',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: (isDarkMode ? AppTheme.textMuted : AppTheme.textMutedLight)
                  .withValues(alpha: 0.3),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
