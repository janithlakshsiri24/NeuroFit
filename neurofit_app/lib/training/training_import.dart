import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:xml/xml.dart';
import 'training_store.dart';

class ImportPreview {
  final List<Record> records;
  final List<String> warnings;
  ImportPreview(this.records, this.warnings);
}

DateTime? parseTrainingDate(String text) {
  final direct = DateTime.tryParse(text);
  if (direct != null) return direct;
  for (final pattern in [
    'yyyy-MM-dd HH:mm:ss',
    'yyyy-MM-dd HH:mm',
    'yyyy-MM-dd',
    'dd MMM yyyy, HH:mm',
    'dd MMM yyyy HH:mm',
    'dd/MM/yyyy HH:mm',
    'dd/MM/yyyy',
    'MM/dd/yyyy HH:mm',
    'MM/dd/yyyy'
  ]) {
    try {
      return DateFormat(pattern, 'en').parseStrict(text);
    } catch (_) {}
  }
  return null;
}

/// Import is a preview first. Recognized sources are normalized to kilograms.
ImportPreview parseTrainingImport(String text, String source,
    {bool pounds = false}) {
  final warnings = <String>[];
  final records = <String, Record>{};
  if (source == 'NeuroFit JSON') {
    final json = jsonDecode(text) as Map;
    if (json['format'] != 'neurofit-training' || json['version'] != 1)
      throw const FormatException('Unsupported NeuroFit export');
    return ImportPreview(
        (json['entities'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
        []);
  }
  if (source == 'Apple Health XML') {
    final document = XmlDocument.parse(text);
    for (final item in document.findAllElements('Record')) {
      if (item.getAttribute('type') != 'HKQuantityTypeIdentifierBodyMass')
        continue;
      final value = double.tryParse(item.getAttribute('value') ?? '');
      final date = DateTime.tryParse(item.getAttribute('startDate') ?? '');
      final unit = item.getAttribute('unit');
      if (value == null ||
          date == null ||
          !['kg', 'lb', 'lbs'].contains(unit)) {
        warnings
            .add('Skipped a weight record with an unsupported unit or date');
        continue;
      }
      final kg = unit == 'kg' ? value : value * 0.45359237;
      if (kg <= 0 || kg > 700) {
        warnings.add('Skipped an invalid body weight');
        continue;
      }
      final id = 'apple-weight:${date.toIso8601String()}';
      records[id] = {
        'id': id,
        'kind': 'weight',
        'date': date.toIso8601String(),
        'kg': kg
      };
    }
    return ImportPreview(records.values.toList(), warnings);
  }
  final rows =
      const CsvToListConverter(shouldParseNumbers: false, allowInvalid: false)
          .convert(text.replaceAll('\r\n', '\n'), eol: '\n');
  final headerIndex = rows.indexWhere((row) =>
      row.any((cell) => cell.toString().toLowerCase().contains('exercise')));
  if (headerIndex < 0)
    throw const FormatException('Could not find the exercise column');
  final headers = rows[headerIndex]
      .map((e) => e.toString().trim().toLowerCase().replaceAll(' ', '_'))
      .toList();
  String cell(List row, List<String> keys) {
    for (final key in keys) {
      final index = headers.indexOf(key);
      if (index >= 0 && index < row.length) return '${row[index]}'.trim();
    }
    return '';
  }

  for (var index = headerIndex + 1; index < rows.length; index++) {
    final row = rows[index];
    if (row.every((c) => '$c'.trim().isEmpty)) continue;
    final date =
        parseTrainingDate(cell(row, ['start_time', 'date', 'start_date']));
    final exercise = cell(row, ['exercise_title', 'exercise_name', 'exercise']);
    if (date == null || exercise.isEmpty) {
      warnings.add('Row ${index + 1}: missing exercise or unsupported date');
      continue;
    }
    final rawWeight =
        cell(row, ['weight_kg', 'weight', 'weight_(kg)', 'weight_(lbs)']);
    final weight = rawWeight.isEmpty ? 0.0 : double.tryParse(rawWeight);
    final rawReps = cell(row, ['reps', 'repetitions']);
    final reps = rawReps.isEmpty ? 0 : int.tryParse(rawReps);
    if (weight == null || weight < 0 || reps == null || reps < 0) {
      warnings.add('Row ${index + 1}: invalid weight or reps');
      continue;
    }
    final title = cell(row, ['title', 'workout_name']);
    final sessionId = 'import:$source:${date.toIso8601String()}:$title';
    final exerciseId =
        'import-exercise:${base64Url.encode(utf8.encode(exercise.toLowerCase())).replaceAll('=', '')}';
    records[exerciseId] = {
      'id': exerciseId,
      'kind': 'exercise',
      'name': exercise,
      'target': 'unspecified',
      'equipment': 'unspecified',
      'instructions': {'en': 'Imported exercise; add your form instructions.'}
    };
    final session = records.putIfAbsent(
        sessionId,
        () => {
              'id': sessionId,
              'kind': 'session',
              'name': title.isEmpty ? source : title,
              'startTime': date.toIso8601String(),
              'endTime': date.toIso8601String(),
              'status': 'completed',
              'source': source
            });
    final seconds =
        double.tryParse(cell(row, ['duration_seconds', 'seconds', 'time'])) ??
            0;
    final km = double.tryParse(cell(row, ['distance_km', 'distance'])) ?? 0;
    final type = cell(row, ['set_type', 'type']).toLowerCase();
    final isPounds = headers.contains('weight_(lbs)') ||
        (pounds &&
            !headers.contains('weight_kg') &&
            !headers.contains('weight_(kg)'));
    session['set:row$index'] = {
      'exerciseId': exerciseId,
      'weight': weight * (isPounds ? 0.45359237 : 1),
      'reps': reps,
      'seconds': seconds,
      'distanceKm': km,
      'type': type.contains('warm')
          ? 'warmup'
          : type.contains('drop')
              ? 'drop'
              : 'working',
      'at': date.toIso8601String(),
      'effort': double.tryParse(cell(row, ['rpe', 'rir'])),
      'effortMode': headers.contains('rir') ? 'RIR' : 'RPE',
      'side': 'both'
    };
  }
  return ImportPreview(records.values.toList(), warnings);
}

Future<void> applyTrainingImport(
    TrainingStore store, ImportPreview preview) async {
  const kinds = {'session', 'routine', 'exercise', 'weight', 'settings'};
  for (final record in preview.records) {
    if (!kinds.contains(record['kind']) || record['id'] is! String) {
      throw const FormatException('Invalid export entity');
    }
  }
  for (final record in preview.records) {
    if (!kinds.contains(record['kind']) || record['id'] is! String)
      throw const FormatException('Invalid export entity');
    await store.edit(
        record['kind'] as String,
        record['id'] as String,
        Map<String, dynamic>.from(record)
          ..remove('id')
          ..remove('kind'));
  }
}
