import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../logic/enums.dart';
import 'vin_service.dart';

class OcrDocumentResult {
  const OcrDocumentResult({
    required this.text,
    this.expiration,
    this.titleHint,
    this.plate,
    this.policyNumber,
    this.insurer,
    this.vin,
    this.brand,
    this.model,
    this.year,
    this.fuel,
    this.horsepower,
  });
  final String text;
  final DateTime? expiration;
  final String? titleHint;
  final String? plate;
  final String? policyNumber;
  final String? insurer;
  final String? vin;
  final String? brand;
  final String? model;
  final int? year;
  final FuelType? fuel;
  final int? horsepower;
}

class OcrService {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> textFromImage(String path) async {
    final input = InputImage.fromFilePath(path);
    final recognized = await _recognizer.processImage(input);
    return recognized.text;
  }

  Future<List<int>> odometerCandidates(String path) async {
    final text = await textFromImage(path);
    return parseOdometerCandidates(text);
  }

  Future<String?> vinFromImage(String path) async {
    final text = await textFromImage(path);
    final candidates = parseVinCandidates(text);
    return candidates.isEmpty ? null : candidates.first;
  }

  static List<String> parseVinCandidates(String text) {
    final normalized =
        text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9\r\n]'), ' ');
    final candidates = <String>{};
    for (final match in RegExp(r'(?<![A-Z0-9])[A-HJ-NPR-Z0-9]{17}(?![A-Z0-9])')
        .allMatches(normalized)) {
      final vin = match.group(0)!;
      if (VinService.validVin(vin)) candidates.add(vin);
    }
    return candidates.toList();
  }

  Future<OcrDocumentResult> documentFromImage(String path) async {
    final text = await textFromImage(path);
    final expiration = parseExpirationDate(text);
    final vins = parseVinCandidates(text);
    return OcrDocumentResult(
      text: text,
      expiration: expiration,
      titleHint: parseDocumentTitleHint(text),
      plate: parsePlate(text),
      policyNumber: parsePolicyNumber(text),
      insurer: parseInsurer(text),
      vin: vins.isEmpty ? null : vins.first,
      brand: parseLabeledValue(
        text,
        r'(?:marque|constructeur|make)',
      ),
      model: parseLabeledValue(text, r'(?:mod[eè]le|model)'),
      year: parseVehicleYear(text),
      fuel: parseFuelType(text),
      horsepower: parseHorsepower(text),
    );
  }

  void dispose() => _recognizer.close();

  static List<int> parseOdometerCandidates(String text) {
    final normalizedText = _normalizeDigits(text);
    final candidates = <int>{};
    final grouped = RegExp(r'(?<!\d)\d{1,3}(?:[ .]\d{3})+(?![\d.,])');
    final standalone = RegExp(r'(?<![\d.,])\d{4,7}(?![\d.,])');
    final noise = RegExp(
      r'\b(trip|temp|temperature|rpm|speed|avg|average|fuel|range)\b|°',
      caseSensitive: false,
    );
    for (final line in normalizedText.split(RegExp(r'[\r\n]+'))) {
      if (noise.hasMatch(line)) continue;
      for (final match in grouped.allMatches(line)) {
        candidates.add(_digits(match.group(0)!));
      }
      for (final match in standalone.allMatches(line)) {
        final value = int.tryParse(match.group(0)!);
        if (value != null && value >= 100 && value <= 9999999) {
          candidates.add(value);
        }
      }
    }
    final result = candidates.toList()..sort((a, b) => b.compareTo(a));
    return result;
  }

  static int _digits(String value) =>
      int.parse(value.replaceAll(RegExp(r'[^0-9]'), ''));

  static String _normalizeDigits(String text) => String.fromCharCodes(
        text.runes.map((rune) {
          if (rune >= 0x0660 && rune <= 0x0669) return rune - 0x0660 + 0x30;
          if (rune >= 0x06F0 && rune <= 0x06F9) return rune - 0x06F0 + 0x30;
          return rune;
        }),
      );

  static DateTime? parseExpirationDate(String text) {
    final expirationContext = RegExp(
      r'\b(expir\w*|valid\w*|échéance|echeance|jusqu\w*)\b',
      caseSensitive: false,
    );
    final lines = text.split(RegExp(r'[\r\n]+'));
    for (final line in lines.where(expirationContext.hasMatch)) {
      final date = _firstDate(_normalizeDigits(line));
      if (date != null) return date;
    }
    return _firstDate(_normalizeDigits(text));
  }

  static DateTime? _firstDate(String text) {
    for (final pattern in [
      RegExp(r'\b(\d{2})[\/-](\d{2})[\/-](\d{4})\b'),
      RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b'),
    ]) {
      for (final match in pattern.allMatches(text)) {
        int year;
        int month;
        int day;
        if (match.group(1)!.length == 4) {
          year = int.parse(match.group(1)!);
          month = int.parse(match.group(2)!);
          day = int.parse(match.group(3)!);
        } else {
          day = int.parse(match.group(1)!);
          month = int.parse(match.group(2)!);
          year = int.parse(match.group(3)!);
        }
        if (month < 1 || month > 12 || day < 1 || day > 31) continue;
        final date = DateTime(year, month, day);
        if (date.year == year && date.month == month && date.day == day) {
          return date;
        }
      }
    }
    return null;
  }

  static String? parseDocumentTitleHint(String text) {
    final insurer = parseInsurer(text);
    if (insurer != null) return insurer;
    final plate = parsePlate(text);
    if (plate != null) return plate;
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;
    return lines.take(2).join(' · ');
  }

  static String? parsePlate(String text) => RegExp(
        r'\b(?:\d{1,4}\s?(?:TU|TN)\s?\d{1,4}|\d{1,4}\s?[A-Z]{1,3}\s?\d{1,4})\b',
        caseSensitive: false,
      ).firstMatch(text)?.group(0)?.trim();

  static String? parsePolicyNumber(String text) {
    final match = RegExp(
      r'(?:n[°o]?\s*(?:de\s*)?police|policy(?:\s*(?:no|number))?)\s*[:#-]?\s*([A-Z0-9][A-Z0-9/-]{2,})',
      caseSensitive: false,
    ).firstMatch(text);
    return match?.group(1)?.trim();
  }

  static String? parseInsurer(String text) {
    final match = RegExp(
      r"""(?:assureur|insurer|compagnie\s+d['’]assurance|insurance\s+company)\s*[:\-]\s*([^\r\n]+)""",
      caseSensitive: false,
    ).firstMatch(text);
    return match?.group(1)?.trim();
  }

  static String? parseLabeledValue(String text, String labels) {
    final match = RegExp(
      '(?:^|\\n)\\s*(?:$labels)\\s*[:\\-]?\\s*([^\\r\\n]+)',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(text);
    final value = match?.group(1)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  static int? parseVehicleYear(String text) {
    final lines = text.split(RegExp(r'[\r\n]+'));
    final yearPattern = RegExp(r'\b(?:19|20)\d{2}\b');
    for (final line in lines) {
      if (RegExp(
        r'(?:année|annee|mise\s+en\s+circulation|date\s+de\s+circulation|year)',
        caseSensitive: false,
      ).hasMatch(line)) {
        final year = yearPattern.firstMatch(_normalizeDigits(line));
        if (year != null) return int.tryParse(year.group(0)!);
      }
    }
    return null;
  }

  static FuelType? parseFuelType(String text) {
    final value = parseLabeledValue(
      text,
      r'(?:énergie|energie|carburant|fuel)',
    )?.toLowerCase();
    if (value == null) return null;
    if (value.contains('diesel') || value.contains('gazole')) {
      return FuelType.diesel;
    }
    if (value.contains('hybride') || value.contains('hybrid')) {
      return FuelType.hybride;
    }
    if (value.contains('électrique') ||
        value.contains('electrique') ||
        value.contains('electric')) {
      return FuelType.electrique;
    }
    if (value.contains('gpl')) return FuelType.gpl;
    if (value.contains('essence') ||
        value.contains('petrol') ||
        value.contains('gasoline')) {
      return FuelType.essence;
    }
    return null;
  }

  static int? parseHorsepower(String text) {
    final value = parseLabeledValue(
      text,
      r'(?:puissance\s+fiscale|chevaux\s+fiscaux|cv\s+fiscaux)',
    );
    if (value == null) return null;
    return int.tryParse(
      RegExp(r'\d+').firstMatch(_normalizeDigits(value))?.group(0) ?? '',
    );
  }
}
