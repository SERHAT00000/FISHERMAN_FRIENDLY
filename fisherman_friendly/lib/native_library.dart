import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'segmentation_service.dart';

class NativeLibrary {
  NativeLibrary._();
  static final NativeLibrary instance = NativeLibrary._();

  ffi.DynamicLibrary? _library;
  final SegmentationService _segmentation = SegmentationService();
  bool _initialized = false;

  bool get isAvailable => _library != null;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _segmentation.initialize();

    try {
      if (Platform.isAndroid || Platform.isLinux) {
        _library = ffi.DynamicLibrary.open('libnative_masking.so');
      } else if (Platform.isWindows) {
        _library = ffi.DynamicLibrary.open('native_masking.dll');
      } else if (Platform.isIOS || Platform.isMacOS) {
        _library = ffi.DynamicLibrary.process();
      }
    } catch (error) {
      debugPrint('Native library yuklenemedi: $error');
    }
  }

  Future<File> prepareImage(File imageFile) async {
    await initialize();

    try {
      final bytes = await imageFile.readAsBytes();
      final original = img.decodeImage(bytes);
      if (original == null) return imageFile;

      // U2Net ile arka plani kaldir
      final masked = await _segmentation.removeBackground(original);

      // Gecici dosyaya kaydet
      final tempDir = await getTemporaryDirectory();
      final tempPath =
          '${tempDir.path}/masked_${DateTime.now().millisecondsSinceEpoch}.png';
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(img.encodePng(masked));

      debugPrint("Maskeleme tamamlandi: $tempPath");
      return tempFile;
    } catch (e) {
      debugPrint("prepareImage hatasi: $e");
      return imageFile;
    }
  }

  void dispose() {
    _segmentation.dispose();
  }
}
