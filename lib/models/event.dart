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
  final String? location;
  final DateTime? startDate;
  final DateTime? endDate;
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
    this.location,
    this.startDate,
    this.endDate,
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
    String? location,
    DateTime? startDate,
    DateTime? endDate,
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
      location: location ?? this.location,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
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
      'location': location,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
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
      location: map['location'] as String?,
      startDate: map['startDate'] != null
          ? DateTime.parse(map['startDate'] as String)
          : null,
      endDate: map['endDate'] != null
          ? DateTime.parse(map['endDate'] as String)
          : null,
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
