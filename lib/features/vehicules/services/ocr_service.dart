import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrDocumentResult {
  const OcrDocumentResult({
    required this.text,
    this.expiration,
    this.titleHint,
    this.plate,
    this.policyNumber,
    this.insurer,
  });
  final String text;
  final DateTime? expiration;
  final String? titleHint;
  final String? plate;
  final String? policyNumber;
  final String? insurer;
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

  Future<OcrDocumentResult> documentFromImage(String path) async {
    final text = await textFromImage(path);
    final expiration = parseExpirationDate(text);
    return OcrDocumentResult(
      text: text,
      expiration: expiration,
      titleHint: parseDocumentTitleHint(text),
      plate: parsePlate(text),
      policyNumber: parsePolicyNumber(text),
      insurer: parseInsurer(text),
    );
  }

  void dispose() => _recognizer.close();

  static List<int> parseOdometerCandidates(String text) {
    final candidates = <int>{};
    final grouped = RegExp(r'(?<!\d)\d{1,3}(?:[ .]\d{3})+(?![\d.,])');
    final standalone = RegExp(r'(?<![\d.,])\d{4,7}(?![\d.,])');
    final noise = RegExp(
      r'\b(trip|temp|temperature|rpm|speed|avg|average|fuel|range)\b|°',
      caseSensitive: false,
    );
    for (final line in text.split(RegExp(r'[\r\n]+'))) {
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

  static DateTime? parseExpirationDate(String text) {
    final expirationContext = RegExp(
      r'\b(expir\w*|valid\w*|échéance|echeance|jusqu\w*)\b',
      caseSensitive: false,
    );
    final lines = text.split(RegExp(r'[\r\n]+'));
    for (final line in lines.where(expirationContext.hasMatch)) {
      final date = _firstDate(line);
      if (date != null) return date;
    }
    return _firstDate(text);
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
}
