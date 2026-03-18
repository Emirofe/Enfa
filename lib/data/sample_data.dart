import '../models/event.dart';

/// Datos de ejemplo para la demo de la app
class SampleData {
  static List<AgendaEvent> getSampleEvents() {
    final now = DateTime.now();
    return [
      AgendaEvent(
        id: '1',
        title: 'Metformina 500mg',
        description: 'Tomar con el desayuno',
        dateTime: DateTime(now.year, now.month, now.day, 8, 0),
        type: EventType.medication,
        dose: '1 tableta',
        frequency: 'Cada 8 horas',
      ),
      AgendaEvent(
        id: '2',
        title: 'Losartán 50mg',
        description: 'Tomar en ayunas',
        dateTime: DateTime(now.year, now.month, now.day, 7, 0),
        type: EventType.medication,
        dose: '1 tableta',
        frequency: 'Diario',
      ),
      AgendaEvent(
        id: '3',
        title: 'Dr. García - Cardiología',
        description: 'Consulta de seguimiento',
        dateTime: DateTime(now.year, now.month, now.day + 1, 10, 30),
        type: EventType.appointment,
      ),
      AgendaEvent(
        id: '4',
        title: 'Caminata en el parque',
        description: '30 minutos de ejercicio',
        dateTime: DateTime(now.year, now.month, now.day + 1, 17, 0),
        type: EventType.activity,
      ),
      AgendaEvent(
        id: '5',
        title: 'Metformina 500mg',
        description: 'Tomar con la comida',
        dateTime: DateTime(now.year, now.month, now.day + 1, 14, 0),
        type: EventType.medication,
        dose: '1 tableta',
        frequency: 'Cada 8 horas',
      ),
      AgendaEvent(
        id: '6',
        title: 'Aspirina 100mg',
        description: 'Tomar después de comer',
        dateTime: DateTime(now.year, now.month, now.day + 2, 15, 0),
        type: EventType.medication,
        dose: '1 tableta',
        frequency: 'Diario',
      ),
      AgendaEvent(
        id: '7',
        title: 'Dr. López - Oftalmología',
        description: 'Revisión anual de vista',
        dateTime: DateTime(now.year, now.month, now.day + 3, 9, 0),
        type: EventType.appointment,
      ),
      AgendaEvent(
        id: '8',
        title: 'Yoga suave',
        description: 'Clase grupal en el centro comunitario',
        dateTime: DateTime(now.year, now.month, now.day + 3, 11, 0),
        type: EventType.activity,
      ),
      AgendaEvent(
        id: '9',
        title: 'Metformina 500mg',
        description: 'Tomar con la cena',
        dateTime: DateTime(now.year, now.month, now.day + 2, 20, 0),
        type: EventType.medication,
        dose: '1 tableta',
        frequency: 'Cada 8 horas',
      ),
    ];
  }
}
