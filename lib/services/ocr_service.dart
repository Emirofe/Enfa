import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer();

  /// Reconoce texto de una imagen
  Future<String> recognizeText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    return recognizedText.text;
  }

  /// Extrae medicamentos del texto reconocido.
  /// Solo detecta medicamentos que coincidan con:
  ///   1. Un nombre seguido de una dosis farmacéutica (ej: Metformina 500mg)
  ///   2. Un medicamento de la lista de fármacos conocidos
  List<ParsedMedication> extractMedications(String text) {
    final medications = <ParsedMedication>[];

    // ── Primero: búsqueda en lista de medicamentos conocidos ──
    medications.addAll(_knownMedicationSearch(text));

    // ── Segundo: detector por patrón nombre+dosis ──
    final alreadyFound = medications.map((m) => m.name.toLowerCase()).toSet();
    final lines = text.split('\n');

    // Solo acepta líneas que realmente tengan patrón nombre + unidad farmacéutica
    final medWithDosePattern = RegExp(
      r'([A-ZÁÉÍÓÚÑa-záéíóúñ]{4,})\s+(\d+\s*(?:mg|ml|mcg|ui|g|gr))',
      caseSensitive: false,
    );

    final dosePattern = RegExp(
      r'(\d+\s*(?:tabletas?|cápsulas?|caps?|tabs?|gotas?|ml|cucharadas?|comprimidos?|grageas?|sobres?))',
      caseSensitive: false,
    );

    final freqPattern = RegExp(
      r'(?:cada\s*(\d+)\s*(?:horas?|hrs?|h)|\d+\s*veces?\s*al\s*d[ií]a|diaria)',
      caseSensitive: false,
    );

    // Excluir palabras que no son medicamentos
    final excludeWords = {
      'nombre', 'fecha', 'firma', 'paciente', 'doctor', 'doctora',
      'diagnostico', 'diagnóstico', 'receta', 'clinica', 'clínica',
      'hospital', 'consultorio', 'teléfono', 'telefono', 'dirección',
      'direccion', 'colonia', 'estado', 'ciudad', 'cedula', 'cédula',
      'folio', 'expediente', 'edad', 'peso', 'talla', 'sexo',
      'indicaciones', 'tratamiento', 'observaciones', 'nota', 'notas',
      'cantidad', 'sello', 'surtir', 'entregar', 'laboratorio',
      'servicio', 'departamento', 'turno', 'cama', 'piso',
      'para', 'tomar', 'aplicar', 'usar', 'veces', 'cada',
      'horario', 'durante', 'días', 'dias', 'semanas',
    };

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.length < 5) continue;

      final matches = medWithDosePattern.allMatches(trimmed);
      for (final match in matches) {
        final name = match.group(1)?.trim() ?? '';
        final dose = match.group(2)?.trim() ?? '';

        if (name.length < 4) continue;
        if (excludeWords.contains(name.toLowerCase())) continue;
        if (alreadyFound.contains(name.toLowerCase())) continue;

        // Buscar dosis de administración y frecuencia en contexto
        final context = trimmed;
        final adminDose = dosePattern.firstMatch(context)?.group(0) ?? '1 tableta';
        final freq = freqPattern.firstMatch(context)?.group(0) ?? 'Diario';

        final displayName = '$name $dose';
        alreadyFound.add(name.toLowerCase());
        medications.add(ParsedMedication(
          name: displayName,
          dose: adminDose,
          frequency: _normalizeFrequency(freq),
        ));
      }
    }

    return medications;
  }

  /// Normaliza frecuencia a formato amigable
  String _normalizeFrequency(String raw) {
    if (raw.contains(RegExp(r'cada\s*4', caseSensitive: false))) return 'Cada 4 hrs';
    if (raw.contains(RegExp(r'cada\s*6', caseSensitive: false))) return 'Cada 6 hrs';
    if (raw.contains(RegExp(r'cada\s*8', caseSensitive: false))) return 'Cada 8 hrs';
    if (raw.contains(RegExp(r'cada\s*12', caseSensitive: false))) return 'Cada 12 hrs';
    if (raw.contains(RegExp(r'cada\s*24', caseSensitive: false))) return 'Diario';
    if (raw.contains(RegExp(r'diaria', caseSensitive: false))) return 'Diario';
    return raw;
  }

  /// Búsqueda por lista de medicamentos conocidos
  List<ParsedMedication> _knownMedicationSearch(String text) {
    final commonMeds = [
      'metformina', 'losartán', 'losartan', 'aspirina', 'enalapril',
      'amlodipino', 'omeprazol', 'simvastatina', 'metoprolol',
      'furosemida', 'atorvastatina', 'clopidogrel', 'insulina',
      'levotiroxina', 'paracetamol', 'ibuprofeno', 'naproxeno',
      'amoxicilina', 'ciprofloxacino', 'ranitidina', 'captopril',
      'glibenclamida', 'diclofenaco', 'prednisona', 'warfarina',
      'gabapentina', 'tramadol', 'clonazepam', 'alprazolam',
      'bezafibrato', 'nifedipino', 'valsartan', 'telmisartan',
      'candesartan', 'irbesartan', 'hidroclorotiazida', 'espironolactona',
      'digoxina', 'amikacina', 'cefalexina', 'claritromicina',
      'azitromicina', 'trimetoprima', 'sulfametoxazol', 'ketorolaco',
      'meloxicam', 'celecoxib', 'metoclopramida', 'domperidona',
      'loperamida', 'butilhioscina', 'complejo b', 'acido folico',
      'ácido fólico', 'hierro', 'calcio', 'vitamina d', 'vitamina b12',
      'pregabalina', 'duloxetina', 'sertralina', 'fluoxetina',
      'amitriptilina', 'carbamazepina', 'fenitoína', 'fenitoina',
      'levetiracetam', 'dexametasona', 'betametasona', 'hidrocortisona',
      'insulina glargina', 'insulina lispro', 'sitagliptina',
      'empagliflozina', 'dapagliflozina', 'liraglutida',
      'rosuvastatina', 'ezetimiba', 'ramipril', 'lisinopril',
      'propranolol', 'atenolol', 'bisoprolol', 'diltiazem',
      'verapamilo', 'isosorbida', 'salbutamol', 'budesonida',
      'montelukast', 'loratadina', 'cetirizina', 'ranitidina',
      'pantoprazol', 'esomeprazol', 'lansoprazol', 'levofloxacino',
      'metronidazol', 'clindamicina', 'doxiciclina', 'rifampicina',
    ];

    final found = <ParsedMedication>[];
    final lowerText = text.toLowerCase();
    final addedNames = <String>{};

    for (final med in commonMeds) {
      if (lowerText.contains(med) && !addedNames.contains(med)) {
        addedNames.add(med);
        // Buscar dosis cercana al nombre
        final idx = lowerText.indexOf(med);
        final nearby = text.substring(idx, (idx + 80).clamp(0, text.length));

        final doseMatch = RegExp(
          r'(\d+\s*(?:mg|ml|g|mcg|ui|gr))',
          caseSensitive: false,
        ).firstMatch(nearby);
        final dose = doseMatch?.group(0) ?? '';

        final freqMatch = RegExp(
          r'(?:cada\s*\d+\s*(?:horas?|hrs?|h)|\d+\s*veces?\s*al\s*d[ií]a|diaria)',
          caseSensitive: false,
        ).firstMatch(nearby);
        final freq = freqMatch?.group(0) ?? 'Diario';

        found.add(ParsedMedication(
          name: '${med[0].toUpperCase()}${med.substring(1)} $dose'.trim(),
          dose: '1 tableta',
          frequency: _normalizeFrequency(freq),
        ));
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
