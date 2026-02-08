import 'dart:typed_data';
import 'file_saver_stub.dart'
    if (dart.library.io) 'file_saver_mobile.dart'
    if (dart.library.html) 'file_saver_web.dart';

/// Abstract class to handle file saving across platforms.
abstract class FileSaver {
  Future<void> saveFile({
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
  });

  static FileSaver get instance => getInstance();
}
