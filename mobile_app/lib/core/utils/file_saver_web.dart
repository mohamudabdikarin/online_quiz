import 'dart:async';
import 'dart:typed_data';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'file_saver.dart';

class WebFileSaver implements FileSaver {
  @override
  Future<void> saveFile({
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
  }) async {
    // Convert Uint8List to JS typed array
    final jsBytes = bytes.toJS;
    
    // Create Blob using package:web
    final blob = web.Blob([jsBytes].toJS, web.BlobPropertyBag(type: mimeType ?? 'application/octet-stream'));
    
    // Create URL
    final url = web.URL.createObjectURL(blob);
    
    try {
      // Create and configure anchor element
      final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
      anchor.href = url;
      anchor.download = fileName;
      anchor.style.display = 'none';
      
      web.document.body?.appendChild(anchor);
      anchor.click();
      anchor.remove();
    } finally {
      // Revoke URL after a small delay to ensure browser processed the click
      Timer(const Duration(seconds: 5), () {
        web.URL.revokeObjectURL(url);
      });
    }
  }
}

FileSaver getInstance() => WebFileSaver();
