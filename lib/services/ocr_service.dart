import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer();

  /// Reconoce texto de una imagen
  Future<String> recognizeText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    return recognizedText.text;
  }

  /// Extrae medicamentos del texto reconocido
  List<ParsedMedication> extractMedications(String text) {
    final medications = <ParsedMedication>[];
    final lines = text.split('\n');

    String? currentName;
    String? currentDose;
    String? currentFrequency;

    // Patrones comunes en recetas mexicanas
    final medNamePattern = RegExp(
      r'(?:^|\d+[\.\)\-]\s*)([A-ZÁÉÍÓÚa-záéíóú]+(?:\s+\d+\s*(?:mg|ml|g|mcg|ui|tabletas?|caps?|cápsulas?)))',
      caseSensitive: false,
    );

    final dosePattern = RegExp(
      r'(\d+\s*(?:tabletas?|cápsulas?|caps?|tabs?|gotas?|ml|cucharadas?))',
      caseSensitive: false,
    );

    final freqPattern = RegExp(
      r'(?:cada\s*(\d+)\s*(?:horas?|hrs?)|(\d+)\s*veces?\s*al\s*día|diaria(?:mente)?|(?:por la\s*)?(?:mañana|tarde|noche))',
      caseSensitive: false,
    );

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      // Buscar nombre de medicamento
      final nameMatch = medNamePattern.firstMatch(trimmed);
      if (nameMatch != null) {
        // Guardar el medicamento anterior si existe
        if (currentName != null) {
          medications.add(
            ParsedMedication(
              name: currentName,
              dose: currentDose ?? '1 tableta',
              frequency: currentFrequency ?? 'Diario',
            ),
          );
        }
        currentName = nameMatch.group(1)?.trim();
        currentDose = null;
        currentFrequency = null;
      }

      // Buscar dosis
      final doseMatch = dosePattern.firstMatch(trimmed);
      if (doseMatch != null && currentName != null) {
        currentDose = doseMatch.group(0)?.trim();
      }

      // Buscar frecuencia
      final freqMatch = freqPattern.firstMatch(trimmed);
      if (freqMatch != null && currentName != null) {
        currentFrequency = freqMatch.group(0)?.trim();
      }
    }

    // Guardar el último medicamento
    if (currentName != null) {
      medications.add(
        ParsedMedication(
          name: currentName,
          dose: currentDose ?? '1 tableta',
          frequency: currentFrequency ?? 'Diario',
        ),
      );
    }

    // Si no se detectaron con regex, intentar detección simple
    if (medications.isEmpty) {
      medications.addAll(_simpleMedicationSearch(text));
    }

    return medications;
  }

  /// Búsqueda simple de medicamentos comunes
  List<ParsedMedication> _simpleMedicationSearch(String text) {
    final commonMeds = [
      'metformina',
      'losartán',
      'losartan',
      'aspirina',
      'enalapril',
      'amlodipino',
      'omeprazol',
      'simvastatina',
      'metoprolol',
      'furosemida',
      'atorvastatina',
      'clopidogrel',
      'insulina',
      'levotiroxina',
      'paracetamol',
      'ibuprofeno',
      'naproxeno',
      'amoxicilina',
      'ciprofloxacino',
      'ranitidina',
      'captopril',
      'glibenclamida',
      'diclofenaco',
      'prednisona',
      'warfarina',
    ];

    final found = <ParsedMedication>[];
    final lowerText = text.toLowerCase();

    for (final med in commonMeds) {
      if (lowerText.contains(med)) {
        // Buscar dosis cercana
        final idx = lowerText.indexOf(med);
        final nearby = text.substring(idx, (idx + 60).clamp(0, text.length));
        final doseMatch = RegExp(
          r'(\d+\s*(?:mg|ml|g|mcg))',
          caseSensitive: false,
        ).firstMatch(nearby);
        final dose = doseMatch?.group(0) ?? '';

        found.add(
          ParsedMedication(
            name: '${med[0].toUpperCase()}${med.substring(1)} $dose'.trim(),
            dose: '1 tableta',
            frequency: 'Diario',
          ),
        );
      }
    }

    return found;
  }

  void dispose() {
    _textRecognizer.close();
  }
}

class ParsedMedication {
  final String name;
  final String dose;
  final String frequency;

  ParsedMedication({
    required this.name,
    required this.dose,
    required this.frequency,
  });
}
