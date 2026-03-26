import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/event.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Callback para cuando se toca una notificación
  static void Function(String? eventId)? onNotificationTap;

  Future<void> initialize() async {
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (onNotificationTap != null && payload != null) {
          onNotificationTap!(payload);
        }
      },
    );

    // Solicitar permiso en Android 13+
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  /// Programa una notificación para un evento
  Future<void> scheduleNotification(AgendaEvent event) async {
    final scheduledDate = tz.TZDateTime.from(event.dateTime, tz.local);

    // No programar si la fecha ya pasó
    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    final androidDetails = AndroidNotificationDetails(
      'kuidia_alarms_v1',
      'Alarmas de Kuidia',
      channelDescription: 'Alertas importantes y alarmas de medicamentos',
      importance: Importance.max,
      priority: Priority.max,
      icon: '@mipmap/ic_launcher',
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      sound: const RawResourceAndroidNotificationSound('professional'),
      enableVibration: true,
      autoCancel: true,
      fullScreenIntent: true,
      styleInformation: BigTextStyleInformation(
        _notificationBody(event),
        contentTitle: '¡Recordatorio!',
        summaryText: 'Kuidia',
      ),
    );

    final details = NotificationDetails(
      android: androidDetails,
    );

    await _plugin.zonedSchedule(
      event.id.hashCode,
      _notificationTitle(event),
      _notificationBody(event),
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: event.id,
    );
  }

  /// Cancela la notificación de un evento
  Future<void> cancelNotification(String eventId) async {
    await _plugin.cancel(eventId.hashCode);
  }

  /// Cancela todas las notificaciones
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  /// Reprograma notificación 10 minutos después (snooze)
  Future<void> snoozeNotification(AgendaEvent event) async {
    final snoozeTime = tz.TZDateTime.now(
      tz.local,
    ).add(const Duration(minutes: 10));

    final androidDetails = const AndroidNotificationDetails(
      'kuidia_alarms_v1',
      'Alarmas de Kuidia',
      channelDescription: 'Alertas importantes y alarmas de medicamentos',
      importance: Importance.max,
      priority: Priority.max,
      icon: '@mipmap/ic_launcher',
      sound: RawResourceAndroidNotificationSound('professional'),
      enableVibration: true,
      fullScreenIntent: true,
    );

    final details = NotificationDetails(android: androidDetails);

    await _plugin.zonedSchedule(
      event.id.hashCode,
      _notificationTitle(event),
      '(Pospuesto) ${_notificationBody(event)}',
      snoozeTime,
      details,
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: event.id,
    );
  }

  String _notificationTitle(AgendaEvent event) {
    switch (event.type) {
      case EventType.medication:
        return 'Hora de tu medicamento';
      case EventType.appointment:
        return 'Tienes una cita médica';
      case EventType.activity:
        return 'Hora de tu actividad';
      case EventType.other:
        return 'Recordatorio';
    }
  }

  String _notificationBody(AgendaEvent event) {
    final buffer = StringBuffer(event.title);
    if (event.dose != null) buffer.write(' · ${event.dose}');
    return buffer.toString();
  }
}
