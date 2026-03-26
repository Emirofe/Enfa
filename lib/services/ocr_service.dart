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
  /// Estrategias (en orden de prioridad):
  ///  0. Formato estructurado "Medicamento N:" con campos etiquetados
  ///  1. Líneas numeradas de receta (ej: "1.- IBUPROFENO...")
  ///  2. Coincidencia directa con lista de medicamentos conocidos
  List<ParsedMedication> extractMedications(String text) {
    // ══════════════════════════════════════════════════════
    // Estrategia 0: Formato Estructurado "Medicamento N:"
    // ══════════════════════════════════════════════════════
    final structuredMeds = _extractStructuredMedications(text);
    if (structuredMeds.isNotEmpty) return structuredMeds;

    // ══════════════════════════════════════════════════════
    // Estrategia 1: Líneas numeradas de receta
    // ══════════════════════════════════════════════════════
    final numberedMeds = _extractNumberedMedications(text);
    if (numberedMeds.isNotEmpty) return numberedMeds;

    // ══════════════════════════════════════════════════════
    // Estrategia 2: Búsqueda en lista de medicamentos conocidos
    // ══════════════════════════════════════════════════════
    final knownMeds = _extractKnownMedications(text);
    return knownMeds;
  }

  // ══════════════════════════════════════════════════════
  // Estrategia 0: Formato Estructurado "Medicamento N:"
  // Ejemplo real de OCR:
  //   "Medicamento 1: - CALCITRIOL/ENVASE CON 50 CAPSULAS .25 mcg
  //    - Clave: 010... - Dosis: 1 capsula - Frecuencia: Cada 24 Hora(s)
  //    - Duración: 30 días"
  // ══════════════════════════════════════════════════════

  List<ParsedMedication> _extractStructuredMedications(String text) {
    final medications = <ParsedMedication>[];

    // Detectar si el texto tiene formato "Medicamento N:"
    final hasStructuredFormat = RegExp(
      r'[Mm]edicamento\s*\d+\s*:',
    ).hasMatch(text);
    if (!hasStructuredFormat) return medications;

    // Dividir el texto en bloques por cada "Medicamento N:"
    final blockPattern = RegExp(
      r'[Mm]edicamento\s*\d+\s*:\s*[-:]?\s*',
    );

    final blockStarts = <int>[];
    for (final match in blockPattern.allMatches(text)) {
      blockStarts.add(match.end);
    }

    for (int i = 0; i < blockStarts.length; i++) {
      final start = blockStarts[i];
      final end = (i + 1 < blockStarts.length)
          ? text.lastIndexOf(RegExp(r'[Mm]edicamento'), blockStarts[i + 1])
          : text.length;
      final blockText = text.substring(start, end.clamp(start, text.length)).trim();

      if (blockText.isEmpty) continue;

      // ── Paso 1: Buscar medicamento conocido en el bloque ──
      String medName = _findKnownMedicationInText(blockText);
      String doseUnit = '';

      if (medName.isNotEmpty) {
        // Encontramos un medicamento conocido, extraer dosis del contexto
        doseUnit = _extractDoseUnit(blockText);
        if (doseUnit.isNotEmpty) {
          medName = '$medName $doseUnit';
        }
      } else {
        // No encontramos uno conocido, intentar extraer el nombre del inicio
        medName = _extractNameFromStructuredBlock(blockText);
      }

      if (medName.isEmpty || medName.length < 3) continue;

      // ── Paso 2: Extraer campos etiquetados ──
      final dose = _extractLabeledField(blockText, r'[Dd]osis') ??
          _extractAdminDose(blockText);
      final freq = _extractLabeledField(blockText, r'[Ff]recuencia') ??
          _extractFrequency(blockText);
      final durationStr = _extractLabeledField(blockText, r'[Dd]uraci[oó]n');
      final duration = durationStr != null
          ? _parseDaysFromString(durationStr)
          : extractDurationDays(blockText);

      // Normalizar
      final normalizedFreq = _normalizeFrequency(freq);
      final normalizedDose = _normalizeDose(dose);

      medications.add(ParsedMedication(
        name: _capitalize(medName.trim()),
        dose: normalizedDose,
        frequency: normalizedFreq,
        durationDays: duration,
      ));
    }

    return medications;
  }

  /// Busca un medicamento conocido dentro de un texto,
  /// incluso si el OCR pegó las palabras (ej: "CALCITRIOLENVASE...")
  String _findKnownMedicationInText(String text) {
    final lowerText = text.toLowerCase().replaceAll(RegExp(r'[^a-záéíóúñ\s]'), ' ');

    // Intentar primero con medicamentos multi-palabra (más específicos)
    for (final med in _knownMedications) {
      if (med.contains(' ') && lowerText.contains(med)) {
        return med[0].toUpperCase() + med.substring(1);
      }
    }

    // Luego con medicamentos de una palabra
    for (final med in _knownMedications) {
      if (med.contains(' ')) continue;

      // Buscar como substring (para manejar OCR que pega palabras)
      // Ej: "calcitriolenvase" contiene "calcitriol"
      if (lowerText.contains(med)) {
        return med[0].toUpperCase() + med.substring(1);
      }
    }

    return '';
  }

  /// Extrae el nombre de un bloque estructurado cuando no se encontró
  /// un medicamento conocido
  String _extractNameFromStructuredBlock(String blockText) {
    String name = blockText;

    // Cortar antes de campos etiquetados
    // Buscar cualquier variación de "Clave:", "Dosis:", "Vía:", etc.
    final cutPatterns = [
      RegExp(r'\s*-?\s*[Cc][li]?ave\s*:', caseSensitive: false),
      RegExp(r'\s*-?\s*[Dd]osis\s*:', caseSensitive: false),
      RegExp(r'\s*-?\s*[Vv][ií]a\s*:', caseSensitive: false),
      RegExp(r'\s*-?\s*[Ff]recuencia\s*:', caseSensitive: false),
      RegExp(r'\s*-?\s*[Dd]uraci[oó]n\s*:', caseSensitive: false),
      RegExp(r'\s*-?\s*[Cc]antidad\s*:', caseSensitive: false),
      RegExp(r'\s*-?\s*[Ii]ndicaciones\s*:', caseSensitive: false),
      // Patrón para códigos numéricos tipo "010.000.1095"
      RegExp(r'\s*-?\s*\d{3}\.\d{3}\.\d{3,4}'),
    ];

    for (final pattern in cutPatterns) {
      final match = pattern.firstMatch(name);
      if (match != null && match.start > 3) {
        name = name.substring(0, match.start);
        break;
      }
    }

    name = name.trim();
    if (name.startsWith('-')) name = name.substring(1).trim();

    // Limpiar packaging info
    name = _cleanPackagingInfo(name);

    return name.trim();
  }

  /// Limpia información de empaque del nombre del medicamento
  String _cleanPackagingInfo(String name) {
    // Quitar "ENVASE CON X ..." y variantes
    name = name.replaceAll(
        RegExp(r'[/,]?\s*ENVASE\s+CON\s+\d+\s+\w+(\s+\w+)?', caseSensitive: false), '');
    name = name.replaceAll(
        RegExp(r'\bENVASE\s+CON\s+\d+\s+\w+(\s+\w+)?', caseSensitive: false), '');

    // Quitar "O TABLETAS", "O CAPSULAS" sueltos
    name = name.replaceAll(
        RegExp(r'\s+O\s+(?:TABLETAS?|C[AÁ]PSULAS?|COMPRIMIDOS?)', caseSensitive: false), '');

    // Quitar "CON X TABLETAS/CAPSULAS"
    name = name.replaceAll(
        RegExp(r'\s+CON\s+\d+\s+(?:TABLETAS?|C[AÁ]PSULAS?|COMPRIMIDOS?)', caseSensitive: false), '');

    // Quitar formas farmacéuticas sueltas del final
    name = name.replaceAll(
        RegExp(r'\s+(?:TABLETAS?|C[AÁ]PSULAS?|CAPSULAS?|COMPRIMIDOS?|GRAGEAS?)\s*$', caseSensitive: false), '');

    // Quitar separador "/" al final
    name = name.replaceAll(RegExp(r'[/,]\s*$'), '');

    // Quitar espacios extras
    name = name.replaceAll(RegExp(r'\s+'), ' ');

    return name.trim();
  }

  /// Extrae un campo etiquetado como "Dosis: 1 capsula"
  /// Maneja saltos de línea entre la etiqueta y el valor
  String? _extractLabeledField(String text, String fieldName) {
    final pattern = RegExp(
      '$fieldName\\s*:\\s*(.+?)(?=\\s*-\\s*(?:[Dd]osis|[Vv][ií]a|[Ff]recuencia|[Dd]uraci[oó]n|[Cc][li]?ave|[Cc]antidad|[Ii]ndicaciones)\\s*:|\\s*\$)',
      caseSensitive: false,
      dotAll: true,
    );
    final match = pattern.firstMatch(text);
    final value = match?.group(1)?.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (value == null || value.isEmpty) return null;
    return value;
  }

  /// Parsea un número de días desde un string como "30 días" o "30dias"
  int? _parseDaysFromString(String text) {
    final match = RegExp(r'(\d+)').firstMatch(text);
    if (match != null) {
      final days = int.tryParse(match.group(1) ?? '');
      if (days != null && days >= 1 && days <= 365) return days;
    }
    return null;
  }

  // ══════════════════════════════════════════════════════
  // Estrategia 1: Líneas Numeradas
  // Ejemplo: "1.- AMOXICILINA / ACIDO CLAVULANICO TABLETAS 875MG"
  //          "1 CADA 12HRS DURANTE 7DIAS"
  // ══════════════════════════════════════════════════════

  List<ParsedMedication> _extractNumberedMedications(String text) {
    final medications = <ParsedMedication>[];
    final addedKeys = <String>{};
    final lines = text.split('\n');

    // Buscar "N.-" "N." "N-" seguido de al menos una letra
    final numberedLinePattern = RegExp(r'^\s*(\d{1,2})\s*[.\-\)]+\s*[A-ZÁÉÍÓÚÑa-záéíóúñ]');
    final blocks = <int, List<String>>{};
    int? currentBlock;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final numMatch = numberedLinePattern.firstMatch(trimmed);
      if (numMatch != null) {
        currentBlock = int.tryParse(numMatch.group(1) ?? '');
        if (currentBlock != null) {
          blocks[currentBlock] = [trimmed];
        }
      } else if (currentBlock != null) {
        if (!_isExcludedLine(trimmed) && !_isGarbageText(trimmed)) {
          blocks[currentBlock]!.add(trimmed);
        }
      }
    }

    for (final entry in blocks.entries) {
      final blockText = entry.value.join(' ');

      // Extraer nombre de la primera línea
      final firstLine = entry.value.first;
      final cleanedFirst =
          firstLine.replaceFirst(RegExp(r'^\s*\d{1,2}\s*[.\-\)]+\s*'), '');

      if (cleanedFirst.isEmpty || cleanedFirst.length < 4) continue;
      if (!_containsMedicationLikeWord(cleanedFirst)) continue;

      String medName = cleanedFirst.trim();

      // Quitar indicaciones de administración
      medName = medName.replaceAll(
          RegExp(r'\s*v[ií]a\s+(?:de\s+)?administraci[oó]n.*', caseSensitive: false), '');
      medName = medName.replaceAll(
          RegExp(r'\s*v[ií]a\s*:\s*oral.*', caseSensitive: false), '');

      if (medName.isEmpty || medName.length < 4) continue;
      if (_isOnlyExcludedWord(medName)) continue;
      if (_isGarbageText(medName)) continue;

      final key = _makeKey(medName);
      if (addedKeys.contains(key)) continue;
      addedKeys.add(key);

      final adminDose = _extractAdminDose(blockText);
      final freq = _extractFrequency(blockText);
      final duration = extractDurationDays(blockText);

      medications.add(ParsedMedication(
        name: _cleanMedName(medName),
        dose: adminDose,
        frequency: freq,
        durationDays: duration,
      ));
    }

    return medications;
  }

  // ══════════════════════════════════════════════════════
  // Estrategia 2: Búsqueda de Medicamentos Conocidos
  // ══════════════════════════════════════════════════════

  List<ParsedMedication> _extractKnownMedications(String text) {
    final medications = <ParsedMedication>[];
    final addedKeys = <String>{};
    final lowerText = text.toLowerCase();

    for (final med in _knownMedications) {
      if (!lowerText.contains(med)) continue;

      final idx = lowerText.indexOf(med);

      // Verificar que es una palabra completa
      final charBefore = idx > 0 ? lowerText[idx - 1] : ' ';
      final charAfter =
          (idx + med.length < lowerText.length) ? lowerText[idx + med.length] : ' ';
      final isWordBound = !RegExp(r'[a-záéíóúñ]').hasMatch(charBefore) &&
          !RegExp(r'[a-záéíóúñ]').hasMatch(charAfter);

      if (!isWordBound) continue;

      final key = _makeKey(med);
      if (addedKeys.contains(key)) continue;
      addedKeys.add(key);

      // Contexto cercano para extraer info
      final endIdx = (idx + 250).clamp(0, text.length);
      final nearby = text.substring(idx, endIdx);
      final dose = _extractDoseUnit(nearby);
      final adminDose = _extractAdminDose(nearby);
      final freq = _extractFrequency(nearby);
      final duration = extractDurationDays(nearby);

      medications.add(ParsedMedication(
        name:
            '${med[0].toUpperCase()}${med.substring(1)}${dose.isNotEmpty ? ' $dose' : ''}'
                .trim(),
        dose: adminDose,
        frequency: freq,
        durationDays: duration,
      ));
    }

    return medications;
  }

  // ══════════════════════════════════════════════════════
  // Utilidades de extracción
  // ══════════════════════════════════════════════════════

  bool _containsMedicationLikeWord(String text) {
    final words = text.split(RegExp(r'[\s/,]+'));
    for (final word in words) {
      final clean = word.replaceAll(RegExp(r'[^a-záéíóúñA-ZÁÉÍÓÚÑ]'), '');
      if (clean.length < 4) continue;
      final lower = clean.toLowerCase();
      if (_excludeWords.contains(lower)) continue;
      if (_dosageForms.contains(lower)) continue;
      return true;
    }
    return false;
  }

  String _makeKey(String name) {
    final clean = name.toLowerCase().replaceAll(RegExp(r'[^a-záéíóúñ]'), '');
    return clean.substring(0, clean.length.clamp(0, 12));
  }

  String _cleanMedName(String name) {
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    name = _cleanPackagingInfo(name);
    return _capitalize(name);
  }

  String _normalizeDose(String dose) {
    if (dose.isEmpty) return '1 tableta';
    return dose.trim();
  }

  bool _isGarbageText(String text) {
    final trimmed = text.trim();
    if (trimmed.length < 3) return true;
    if (RegExp(r'^[\d\s.,;:xX\-\+\(\)]+$').hasMatch(trimmed)) return true;
    if (RegExp(r'^\d+[.:]\d+').hasMatch(trimmed)) return true;
    if (RegExp(r'\d+\.\d+x', caseSensitive: false).hasMatch(trimmed)) return true;
    final letters = trimmed.replaceAll(RegExp(r'[^a-záéíóúñA-ZÁÉÍÓÚÑ]'), '');
    if (letters.length < 3) return true;
    if (_uiWords.contains(trimmed.toLowerCase())) return true;
    return false;
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      if (RegExp(r'^\d').hasMatch(word)) return word;
      if (RegExp(r'^[A-Z]{2,}\d').hasMatch(word)) return word;
      if (RegExp(r'^(?:mg|ml|mcg|ui|gr)$', caseSensitive: false).hasMatch(word)) {
        return word.toLowerCase();
      }
      // Palabras cortas como "de", "con", "al" en minúscula
      if (RegExp(r'^(de|del|con|al|el|la|los|las|en|y|o|a)$', caseSensitive: false).hasMatch(word)) {
        return word.toLowerCase();
      }
      return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
    }).join(' ');
  }

  String _extractDoseUnit(String text) {
    final match = RegExp(
      r'\.?\s*(\d+(?:\.\d+)?\s*(?:mg|ml|g|mcg|ui|gr)(?:\s*/\s*\d+\s*(?:mg|ml))?)',
      caseSensitive: false,
    ).firstMatch(text);
    return match?.group(1)?.trim() ?? '';
  }

  String _extractAdminDose(String text) {
    final match = RegExp(
      r'(\d+(?:\.\d+)?\s*(?:tabletas?|cápsulas?|capsulas?|caps?|tabs?|gotas?|cucharadas?|cucharaditas?|comprimidos?|grageas?|sobres?|ampolletas?|disparos?|tazas?|ml))',
      caseSensitive: false,
    ).firstMatch(text);
    return match?.group(0)?.trim() ?? '1 tableta';
  }

  String _extractFrequency(String text) {
    // Formato "Cada N Hora(s)"
    final matchHoras = RegExp(
      r'cada\s*(\d+)\s*hora\(?s?\)?',
      caseSensitive: false,
    ).firstMatch(text);
    if (matchHoras != null) {
      return _normalizeFrequency(matchHoras.group(0)!);
    }

    // Formato general
    final match = RegExp(
      r'(?:cada\s*\d+\s*(?:horas?|hrs?|h)|cada\s*evacuaci[oó]n(?:\s*l[ií]quida)?|\d+\s*veces?\s*al\s*d[ií]a|diaria(?:mente)?|en\s*ayunas|antes?\s*de\s*(?:comer|dormir)|despu[eé]s?\s*de\s*comer|por\s*la\s*(?:mañana|noche|tarde)|al\s*medio\s*d[ií]a)',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return 'Cada 24 hrs';
    return _normalizeFrequency(match.group(0)!);
  }

  String _normalizeFrequency(String raw) {
    final lower = raw.toLowerCase();
    if (RegExp(r'cada\s*4').hasMatch(lower)) return 'Cada 4 hrs';
    if (RegExp(r'cada\s*6').hasMatch(lower)) return 'Cada 6 hrs';
    if (RegExp(r'cada\s*8').hasMatch(lower)) return 'Cada 8 hrs';
    if (RegExp(r'cada\s*12').hasMatch(lower)) return 'Cada 12 hrs';
    if (RegExp(r'cada\s*24').hasMatch(lower)) return 'Cada 24 hrs';
    if (lower.contains('evacuaci')) return 'Cada evacuación';
    if (lower.contains('diaria')) return 'Cada 24 hrs';
    if (lower.contains('ayunas')) return 'En ayunas';
    if (lower.contains('medio')) return 'Al medio día';
    if (lower.contains('mañana')) return 'Por la mañana';
    if (lower.contains('noche')) return 'Por la noche';
    if (lower.contains('tarde')) return 'Por la tarde';
    return raw;
  }

  bool _isExcludedLine(String line) {
    return RegExp(
      r'(?:^(?:nombre|fecha|edad|sexo|peso|talla|alergias|observaciones|horario|favor)\b|doctor|dr\.|dra\.|paciente|c[eé]dula|firma|cl[ií]nica|hospital|consultorio|tel[eé]fono|direcci[oó]n|colonia|c\.p\.|rfc|curp|imss|issste|no\.\s*de|folio|expediente|sello|turno|cama|piso|servicio|universidad|m[eé]dico\s*general|profesional|realizarse|anticuerpos|descarta|virus|pr[oó]xima\s*cita|n[uú]mero\s*de\s*exped|fecha\s*(?:de\s*)?(?:nacim|elabor)|copia|surtir|entregar)',
      caseSensitive: false,
    ).hasMatch(line);
  }

  bool _isOnlyExcludedWord(String text) {
    final lower = text.toLowerCase().trim();
    return _excludeWords.contains(lower) ||
        _dosageForms.contains(lower) ||
        _isExcludedLine(lower);
  }

  // ══════════════════════════════════════════════════════
  // Listas de exclusión
  // ══════════════════════════════════════════════════════

  static final Set<String> _uiWords = {
    'reintentar', 'aceptar', 'responder', 'cancelar', 'enviar',
    'compartir', 'guardar', 'eliminar', 'editar', 'copiar',
    'reenviar', 'descargar', 'abrir', 'cerrar',
    'hoy', 'ayer', 'mañana', 'ahora',
  };

  static final Set<String> _excludeWords = {
    'nombre', 'fecha', 'firma', 'paciente', 'doctor', 'doctora',
    'diagnostico', 'diagnóstico', 'receta', 'clinica', 'clínica',
    'hospital', 'consultorio', 'teléfono', 'telefono', 'dirección',
    'direccion', 'colonia', 'estado', 'ciudad', 'cedula', 'cédula',
    'folio', 'expediente', 'edad', 'peso', 'talla', 'sexo',
    'indicaciones', 'tratamiento', 'observaciones', 'nota', 'notas',
    'cantidad', 'sello', 'surtir', 'entregar', 'laboratorio',
    'servicio', 'departamento', 'turno', 'cama', 'piso',
    'para', 'tomar', 'aplicar', 'usar', 'veces', 'cada',
    'horario', 'durante', 'días', 'dias', 'semanas', 'meses',
    'oral', 'nasal', 'intramuscular', 'intravenoso', 'subcutánea',
    'dosis', 'presentación', 'presentacion', 'negativo', 'positivo',
    'realizarse', 'estudio', 'anticuerpos', 'virus', 'descarta',
    'favor', 'traer', 'próxima', 'proxima', 'cita',
    'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo',
    'horas', 'general', 'médico', 'medico', 'profesional', 'universidad',
    'rinofaringitis', 'aguda', 'crónica', 'cronica',
    'clave', 'envase', 'medicamentos', 'medicamento',
    'local', 'nacional', 'partero', 'parteros', 'numero',
    'elaboracion', 'elaboración', 'nacimiento', 'copia',
  };

  static final Set<String> _dosageForms = {
    'capsula', 'cápsula', 'capsulas', 'cápsulas',
    'tableta', 'tabletas', 'tab', 'tabs',
    'gragea', 'grageas', 'comprimido', 'comprimidos',
    'jarabe', 'suspensión', 'suspension', 'solución', 'solucion',
    'gotas', 'crema', 'pomada', 'ungüento', 'unguento',
    'inyectable', 'ampolleta', 'ampolletas', 'inyección', 'inyeccion',
    'supositorio', 'supositorios', 'óvulo', 'óvulos', 'ovulo', 'ovulos',
    'parche', 'parches', 'spray', 'aerosol', 'inhalador',
    'sobre', 'sobres', 'polvo', 'granulado',
    'gel', 'loción', 'locion', 'shampoo', 'champú',
    'colirio', 'oftálmico', 'oftalmico', 'ótico', 'otico',
    'administracion', 'administración', 'disparos', 'disparo',
    'liquida', 'líquida',
  };

  // ══════════════════════════════════════════════════════
  // Base de datos de medicamentos conocidos
  // ══════════════════════════════════════════════════════

  static const List<String> _knownMedications = [
    // ── Diabetes ──
    'metformina', 'glibenclamida', 'glimepirida', 'pioglitazona',
    'sitagliptina', 'linagliptina', 'vildagliptina', 'saxagliptina',
    'empagliflozina', 'dapagliflozina', 'canagliflozina',
    'liraglutida', 'semaglutida', 'dulaglutida', 'exenatida',
    'insulina', 'insulina glargina', 'insulina lispro', 'insulina nph',
    'insulina aspart', 'insulina detemir', 'acarbosa', 'repaglinida',

    // ── Hipertensión / Cardiovascular ──
    'losartan', 'losartán', 'enalapril', 'captopril', 'ramipril',
    'lisinopril', 'perindopril', 'trandolapril', 'benazepril',
    'valsartan', 'telmisartan', 'candesartan', 'irbesartan', 'olmesartan',
    'amlodipino', 'nifedipino', 'felodipino', 'lercanidipino',
    'diltiazem', 'verapamilo',
    'metoprolol', 'propranolol', 'atenolol', 'bisoprolol', 'carvedilol',
    'nebivolol', 'labetalol',
    'hidroclorotiazida', 'clortalidona', 'indapamida',
    'furosemida', 'espironolactona', 'torasemida', 'amilorida',
    'digoxina', 'amiodarona', 'flecainida',
    'isosorbida', 'nitroglicerina', 'hidralazina',
    'clopidogrel', 'aspirina',
    'warfarina', 'acenocumarol', 'rivaroxaban', 'apixaban', 'enoxaparina',
    'ticagrelor', 'prasugrel',

    // ── Colesterol / Lípidos ──
    'atorvastatina', 'rosuvastatina', 'simvastatina', 'pravastatina',
    'lovastatina', 'fluvastatina',
    'ezetimiba', 'bezafibrato', 'fenofibrato', 'gemfibrozil',

    // ── Analgésicos / Antiinflamatorios ──
    'paracetamol', 'acetaminofen', 'acetaminofén',
    'ibuprofeno', 'naproxeno', 'diclofenaco', 'ketorolaco',
    'meloxicam', 'piroxicam', 'indometacina', 'celecoxib',
    'nimesulida', 'etoricoxib', 'ketoprofeno',
    'tramadol', 'buprenorfina', 'morfina', 'oxicodona',
    'metamizol', 'dipirona',
    'pregabalina', 'gabapentina',

    // ── Gastrointestinal ──
    'omeprazol', 'pantoprazol', 'esomeprazol', 'lansoprazol', 'rabeprazol',
    'ranitidina', 'famotidina', 'cimetidina',
    'metoclopramida', 'domperidona', 'ondansetron',
    'butilhioscina', 'loperamida', 'sucralfato', 'misoprostol',
    'lactulosa', 'mesalazina', 'sulfasalazina',

    // ── Antibióticos ──
    'amoxicilina', 'ampicilina', 'dicloxacilina', 'penicilina',
    'cefalexina', 'cefuroxima', 'ceftriaxona', 'cefixima',
    'azitromicina', 'claritromicina', 'eritromicina',
    'ciprofloxacino', 'levofloxacino', 'moxifloxacino', 'norfloxacino',
    'trimetoprima', 'sulfametoxazol',
    'metronidazol', 'tinidazol',
    'clindamicina', 'linezolid', 'vancomicina',
    'doxiciclina', 'tetraciclina', 'minociclina',
    'nitrofurantoina', 'fosfomicina',
    'amikacina', 'gentamicina', 'tobramicina',
    'rifampicina', 'isoniazida', 'pirazinamida', 'etambutol',
    'fluconazol', 'itraconazol', 'ketoconazol', 'nistatina',

    // ── Antivirales / Antigripales ──
    'amantadina', 'amantodina', 'oseltamivir', 'aciclovir', 'valaciclovir',

    // ── Antihistamínicos / Antialérgicos ──
    'loratadina', 'cetirizina', 'levocetirizina', 'desloratadina',
    'fexofenadina', 'clorfenamina', 'difenhidramina', 'hidroxizina',

    // ── Psiquiátricos / Neurológicos ──
    'sertralina', 'fluoxetina', 'paroxetina', 'citalopram', 'escitalopram',
    'venlafaxina', 'duloxetina', 'desvenlafaxina', 'mirtazapina',
    'amitriptilina', 'imipramina', 'nortriptilina', 'trazodona',
    'clonazepam', 'alprazolam', 'diazepam', 'lorazepam', 'bromazepam',
    'midazolam', 'zolpidem',
    'risperidona', 'quetiapina', 'olanzapina', 'aripiprazol', 'haloperidol',
    'carbamazepina', 'oxcarbazepina', 'valproato',
    'fenitoina', 'levetiracetam', 'lamotrigina', 'topiramato',
    'donepezilo', 'memantina', 'rivastigmina',
    'levodopa', 'carbidopa', 'pramipexol',
    'baclofeno', 'tizanidina', 'ciclobenzaprina',

    // ── Respiratorio ──
    'salbutamol', 'salmeterol', 'formoterol',
    'budesonida', 'fluticasona', 'beclometasona', 'mometasona',
    'ipratropio', 'tiotropio',
    'montelukast', 'teofilina',
    'ambroxol', 'bromhexina', 'acetilcisteina',
    'dextrometorfano', 'benzonatato',
    'stetimar', 'nasalub',

    // ── Corticoides ──
    'prednisona', 'prednisolona', 'dexametasona', 'betametasona',
    'hidrocortisona', 'metilprednisolona', 'deflazacort',

    // ── Tiroides ──
    'levotiroxina', 'liotironina', 'metimazol', 'propiltiouracilo',

    // ── Vitaminas / Suplementos ──
    'complejo b', 'vitamina b12', 'vitamina d', 'vitamina c',
    'vitamina e', 'vitamina k',
    'sulfato ferroso', 'hierro polimaltosado',
    'carbonato de calcio',
    'zinc', 'magnesio', 'omega 3',
    'electrolitos', 'electrolitos orales',

    // ── Urología ──
    'tamsulosina', 'alfuzosina', 'doxazosina',
    'finasterida', 'dutasterida',
    'tolterodina', 'oxibutinina', 'sildenafil', 'tadalafil',

    // ── Otros ──
    'alopurinol', 'colchicina', 'metotrexato', 'hidroxicloroquina',
    'azatioprina', 'ciclosporina', 'micofenolato',
    'calcitriol', 'alfacalcidol',
    'acido clavulanico', 'ácido clavulánico',
    'hioscina',
  ];

  /// Extrae la duración del tratamiento del texto.
  int? extractDurationDays(String text) {
    // Patrón 0: "Duración: X días" (formato estructurado)
    final matchDuracion = RegExp(
      r'duraci[oó]n\s*:?\s*(\d+)\s*(?:d[ií]as?|dias?)?',
      caseSensitive: false,
    ).firstMatch(text);
    if (matchDuracion != null) {
      final days = int.tryParse(matchDuracion.group(1) ?? '');
      if (days != null && days >= 1 && days <= 365) return days;
    }

    // Patrón 1: "durante [por] X días"
    final match1 = RegExp(
      r'(?:durante\s*(?:por)?\s*|por\s+)(\d+)\s*(?:d[ií]as?|dias?)',
      caseSensitive: false,
    ).firstMatch(text);
    if (match1 != null) {
      final days = int.tryParse(match1.group(1) ?? '');
      if (days != null && days >= 1 && days <= 365) return days;
    }

    // Patrón 2: "DURANTE 7DIAS" (sin espacio)
    final matchNoSpace = RegExp(
      r'durante\s*(\d+)\s*d[ií]as?',
      caseSensitive: false,
    ).firstMatch(text);
    if (matchNoSpace != null) {
      final days = int.tryParse(matchNoSpace.group(1) ?? '');
      if (days != null && days >= 1 && days <= 365) return days;
    }

    // Patrón 3: "X días de tratamiento"
    final match2 = RegExp(
      r'(\d+)\s*(?:d[ií]as?|dias?)\s*de\s*tratamiento',
      caseSensitive: false,
    ).firstMatch(text);
    if (match2 != null) {
      final days = int.tryParse(match2.group(1) ?? '');
      if (days != null && days >= 2 && days <= 365) return days;
    }

    return null;
  }

  void dispose() {
    _textRecognizer.close();
  }
}

class ParsedMedication {
  final String name;
  final String dose;
  final String frequency;
  final int? durationDays;

  ParsedMedication({
    required this.name,
    required this.dose,
    required this.frequency,
    this.durationDays,
  });
}
