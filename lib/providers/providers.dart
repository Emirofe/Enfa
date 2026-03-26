import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/event.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

// ─── Database ───
final databaseProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

// ─── Notification ───
final notificationProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

// ─── Fecha seleccionada ───
final selectedDateProvider = StateProvider<DateTime>((ref) {
  return DateTime.now();
});

// ─── Todos los eventos ───
final eventsProvider = AsyncNotifierProvider<EventsNotifier, List<AgendaEvent>>(
  EventsNotifier.new,
);

class EventsNotifier extends AsyncNotifier<List<AgendaEvent>> {
  @override
  Future<List<AgendaEvent>> build() async {
    final db = ref.read(databaseProvider);
    return await db.getEvents();
  }

  Future<void> addEvent(AgendaEvent event) async {
    final db = ref.read(databaseProvider);
    final notifier = ref.read(notificationProvider);

    await db.insertEvent(event);
    await notifier.scheduleNotification(event);

    state = AsyncData(await db.getEvents());
  }

  Future<void> updateEvent(AgendaEvent event) async {
    final db = ref.read(databaseProvider);
    final notifier = ref.read(notificationProvider);

    await db.updateEvent(event);
    await notifier.cancelNotification(event.id);
    if (!event.isCompleted) {
      await notifier.scheduleNotification(event);
    }

    state = AsyncData(await db.getEvents());
  }

  Future<void> deleteEvent(String id) async {
    final db = ref.read(databaseProvider);
    final notifier = ref.read(notificationProvider);

    await db.deleteEvent(id);
    await notifier.cancelNotification(id);

    state = AsyncData(await db.getEvents());
  }

  Future<void> markCompleted(String id, bool completed) async {
    final db = ref.read(databaseProvider);
    final notifier = ref.read(notificationProvider);
    
    final eventsList = await db.getEvents();
    final event = eventsList.firstWhere((e) => e.id == id);

    if (completed) {
      await notifier.cancelNotification(id);
      
      // Auto-generar la siguiente dosis si es medicamento con frecuencia
      if (event.type == EventType.medication && event.frequency != null) {
        DateTime? nextDate;
        
        switch (event.frequency) {
          case 'Cada 8 hrs':
            nextDate = event.dateTime.add(const Duration(hours: 8));
            break;
          case 'Cada 12 hrs':
            nextDate = event.dateTime.add(const Duration(hours: 12));
            break;
          case 'Cada 24 hrs':
            nextDate = event.dateTime.add(const Duration(hours: 24));
            break;
          case 'Una vez a la semana':
            nextDate = event.dateTime.add(const Duration(days: 7));
            break;
        }

        // Verificar que no sobrepase el periodo establecido (si lo hay)
        if (nextDate != null && (event.endDate == null || nextDate.isBefore(event.endDate!))) {
          // Actualizamos el evento actual para desplazarlo hacia el futuro
          // De esta manera no se "tacha" y deja basura atras, sino que avanza
          final advancedEvent = event.copyWith(
            dateTime: nextDate,
            isCompleted: false,
          );
          await db.updateEvent(advancedEvent);
          if (advancedEvent.dateTime.isAfter(DateTime.now())) {
            await notifier.scheduleNotification(advancedEvent);
          }
        } else {
           // Si ya no genera más dosis, lo marcamos completado simplemente
           await db.markEventCompleted(id, true);
        }
      } else {
        // Si no es un medicamento repetitivo, se completa normal
        await db.markEventCompleted(id, true);
      }
    } else {
      // Re-agendar si se desmarcó accidentalmente y la fecha es futura
      await db.markEventCompleted(id, false);
      if (event.dateTime.isAfter(DateTime.now())) {
        await notifier.scheduleNotification(event);
      }
    }

    state = AsyncData(await db.getEvents());
  }

  Future<void> snoozeEvent(AgendaEvent event) async {
    final snoozedTime = DateTime.now().add(const Duration(minutes: 10));
    final snoozedEvent = event.copyWith(dateTime: snoozedTime);
    await updateEvent(snoozedEvent);
  }

  Future<void> refresh() async {
    final db = ref.read(databaseProvider);
    state = AsyncData(await db.getEvents());
  }
}

// ─── Eventos del día seleccionado ───
final dayEventsProvider = Provider<List<AgendaEvent>>((ref) {
  final selectedDate = ref.watch(selectedDateProvider);
  final eventsAsync = ref.watch(eventsProvider);

  return eventsAsync.when(
    data: (events) {
      return events.where((e) {
        // Coincide con el dateTime exacto
        final matchesExact = e.dateTime.year == selectedDate.year &&
            e.dateTime.month == selectedDate.month &&
            e.dateTime.day == selectedDate.day;

        // O cae dentro del rango startDate..endDate
        bool matchesRange = false;
        if (e.startDate != null && e.endDate != null) {
          final dayStart = DateTime(
              selectedDate.year, selectedDate.month, selectedDate.day);
          final rangeStart = DateTime(
              e.startDate!.year, e.startDate!.month, e.startDate!.day);
          final rangeEnd = DateTime(
              e.endDate!.year, e.endDate!.month, e.endDate!.day);
          matchesRange = !dayStart.isBefore(rangeStart) &&
              !dayStart.isAfter(rangeEnd);
        }

        return matchesExact || matchesRange;
      }).toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    },
    loading: () => [],
    error: (_, _) => [],
  );
});

// ─── Ajustes ───
final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class AppSettings {
  final double fontSize;
  final bool highContrast;
  final double volume;
  final bool vibration;
  final bool darkMode;
  final String? emergencyContact;
  final bool onboardingCompleted;
  final bool homeGuideShown;
  final double vibrationIntensity;

  const AppSettings({
    this.fontSize = 1.0,
    this.highContrast = true,
    this.volume = 0.8,
    this.vibration = true,
    this.darkMode = false,
    this.emergencyContact,
    this.onboardingCompleted = false,
    this.homeGuideShown = false,
    this.vibrationIntensity = 0.8,
  });

  AppSettings copyWith({
    double? fontSize,
    bool? highContrast,
    double? volume,
    bool? vibration,
    bool? darkMode,
    String? emergencyContact,
    bool? onboardingCompleted,
    bool? homeGuideShown,
    double? vibrationIntensity,
  }) {
    return AppSettings(
      fontSize: fontSize ?? this.fontSize,
      highContrast: highContrast ?? this.highContrast,
      volume: volume ?? this.volume,
      vibration: vibration ?? this.vibration,
      darkMode: darkMode ?? this.darkMode,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      homeGuideShown: homeGuideShown ?? this.homeGuideShown,
      vibrationIntensity: vibrationIntensity ?? this.vibrationIntensity,
    );
  }
}

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final db = ref.read(databaseProvider);
    final settings = await db.getAllSettings();

    return AppSettings(
      fontSize: double.tryParse(settings['fontSize']?.toString() ?? '') ?? 1.0,
      highContrast: settings['highContrast']?.toString() != 'false',
      volume: double.tryParse(settings['volume']?.toString() ?? '') ?? 0.8,
      vibration: settings['vibration']?.toString() != 'false',
      darkMode: settings['darkMode']?.toString() == 'true',
      emergencyContact: settings['emergencyContact']?.toString(),
      onboardingCompleted: settings['onboardingCompleted']?.toString() == 'true',
      homeGuideShown: settings['homeGuideShown']?.toString() == 'true',
      vibrationIntensity: double.tryParse(settings['vibrationIntensity']?.toString() ?? '') ?? 0.8,
    );
  }

  Future<void> _save(String key, String value) async {
    final db = ref.read(databaseProvider);
    await db.saveSetting(key, value);
  }

  Future<void> setFontSize(double size) async {
    await _save('fontSize', size.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(fontSize: size));
  }

  Future<void> setHighContrast(bool value) async {
    await _save('highContrast', value.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(highContrast: value));
  }

  Future<void> setVolume(double value) async {
    await _save('volume', value.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(volume: value));
  }

  Future<void> setVibration(bool value) async {
    await _save('vibration', value.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(vibration: value));
  }

  Future<void> setDarkMode(bool value) async {
    await _save('darkMode', value.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(darkMode: value));
  }

  Future<void> setEmergencyContact(String contact) async {
    await _save('emergencyContact', contact);
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(emergencyContact: contact));
  }

  Future<void> setVibrationIntensity(double value) async {
    await _save('vibrationIntensity', value.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(vibrationIntensity: value));
  }

  Future<void> setOnboardingCompleted(bool value) async {
    await _save('onboardingCompleted', value.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(onboardingCompleted: value));
  }

  Future<void> setHomeGuideShown(bool value) async {
    await _save('homeGuideShown', value.toString());
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(homeGuideShown: value));
  }
}
