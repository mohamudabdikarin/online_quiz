import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'file_saver.dart';

class MobileFileSaver implements FileSaver {
  @override
  Future<void> saveFile({
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
  }) async {
    try {
      // Try to let the user pick a directory for permanent saving
      String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
      
      if (selectedDirectory != null) {
        final path = '$selectedDirectory/$fileName';
        final file = File(path);
        await file.writeAsBytes(bytes);
        return; // Success
      }
    } catch (e) {
      // Fallback to sharing if directory picking fails or is restricted
    }

    // Default to sharing if directory picking was cancelled or failed
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/$fileName';
    final file = File(path);
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(path, mimeType: mimeType)],
      subject: 'Export: $fileName',
    );
  }
}

FileSaver getInstance() => MobileFileSaver();
