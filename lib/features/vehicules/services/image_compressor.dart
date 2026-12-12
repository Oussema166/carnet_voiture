import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ImageCompressor {
  static const int maxLongestSide = 1600;
  static const int jpegQuality = 80;

  Future<String> compress(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Image illisible.');
    final oriented = img.bakeOrientation(decoded);
    final resized = oriented.width >= oriented.height
        ? (oriented.width > maxLongestSide
            ? img.copyResize(oriented, width: maxLongestSide)
            : oriented)
        : (oriented.height > maxLongestSide
            ? img.copyResize(oriented, height: maxLongestSide)
            : oriented);
    final output = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(output.path, 'vehicule_documents'));
    if (!await directory.exists()) await directory.create(recursive: true);
    final target = p.join(directory.path, '${const Uuid().v4()}.jpg');
    await File(
      target,
    ).writeAsBytes(img.encodeJpg(resized, quality: jpegQuality), flush: true);
    return target;
  }
}
