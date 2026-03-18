/// Modelos de datos para Kuidia
library;

enum EventType { medication, appointment, activity, other }

class AgendaEvent {
  final String id;
  final String title;
  final String? description;
  final DateTime dateTime;
  final EventType type;
  final String? dose;
  final String? frequency;
  final String? imagePath;
  final bool isCompleted;

  AgendaEvent({
    required this.id,
    required this.title,
    this.description,
    required this.dateTime,
    required this.type,
    this.dose,
    this.frequency,
    this.imagePath,
    this.isCompleted = false,
  });

  AgendaEvent copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dateTime,
    EventType? type,
    String? dose,
    String? frequency,
    String? imagePath,
    bool? isCompleted,
  }) {
    return AgendaEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      type: type ?? this.type,
      dose: dose ?? this.dose,
      frequency: frequency ?? this.frequency,
      imagePath: imagePath ?? this.imagePath,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  /// Convierte a Map para SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dateTime': dateTime.toIso8601String(),
      'type': type.index,
      'dose': dose,
      'frequency': frequency,
      'imagePath': imagePath,
      'isCompleted': isCompleted ? 1 : 0,
    };
  }

  /// Crea desde Map de SQLite
  factory AgendaEvent.fromMap(Map<String, dynamic> map) {
    return AgendaEvent(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      dateTime: DateTime.parse(map['dateTime'] as String),
      type: EventType.values[map['type'] as int],
      dose: map['dose'] as String?,
      frequency: map['frequency'] as String?,
      imagePath: map['imagePath'] as String?,
      isCompleted: (map['isCompleted'] as int) == 1,
    );
  }

  String get typeLabel {
    switch (type) {
      case EventType.medication:
        return 'Medicamento';
      case EventType.appointment:
        return 'Cita Médica';
      case EventType.activity:
        return 'Actividad';
      case EventType.other:
        return 'Otro';
    }
  }
}
