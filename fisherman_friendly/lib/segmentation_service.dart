import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';
import 'package:image/image.dart' as img;

class SegmentationService {
  OrtSession? _session;
  static const int SEG_SIZE = 320;

  Future<void> initialize() async {
    if (_session != null) return;
    try {
      OrtEnv.instance.init();
      final sessionOptions = OrtSessionOptions();
      final rawAsset = await rootBundle.load('assets/u2net.onnx');
      final bytes = rawAsset.buffer.asUint8List();
      _session = OrtSession.fromBuffer(bytes, sessionOptions);
      debugPrint("U2Net ONNX yüklendi ✅");
    } catch (e) {
      debugPrint("U2Net yüklenemedi: $e");
    }
  }

  Future<img.Image> removeBackground(img.Image original) async {
    if (_session == null) await initialize();
    if (_session == null) return original;

    final resized = img.copyResize(original, width: SEG_SIZE, height: SEG_SIZE);

    const mean = [0.485, 0.456, 0.406];
    const std = [0.229, 0.224, 0.225];

    final inputData = Float32List(1 * 3 * SEG_SIZE * SEG_SIZE);
    for (int y = 0; y < SEG_SIZE; y++) {
      for (int x = 0; x < SEG_SIZE; x++) {
        final p = resized.getPixel(x, y);
        final idx = y * SEG_SIZE + x;
        inputData[0 * SEG_SIZE * SEG_SIZE + idx] =
            (p.r / 255.0 - mean[0]) / std[0];
        inputData[1 * SEG_SIZE * SEG_SIZE + idx] =
            (p.g / 255.0 - mean[1]) / std[1];
        inputData[2 * SEG_SIZE * SEG_SIZE + idx] =
            (p.b / 255.0 - mean[2]) / std[2];
      }
    }

    final inputTensor = OrtValueTensor.createTensorWithDataList(inputData, [
      1,
      3,
      SEG_SIZE,
      SEG_SIZE,
    ]);

    final outputs = await _session!.runAsync(OrtRunOptions(), {
      'input.1': inputTensor,
    });
    inputTensor.release();

    final rawValue = outputs?[0]?.value;
    if (rawValue == null) {
      debugPrint("Mask output null geldi!");
      outputs?.forEach((e) => e?.release());
      return original;
    }

    List<List<double>> maskRaw;
    try {
      if (rawValue is List) {
        final level1 = rawValue[0] as List;
        final level2 = level1[0] as List;
        maskRaw = level2
            .map(
              (row) => (row as List).map((v) => (v as num).toDouble()).toList(),
            )
            .toList();
      } else if (rawValue is Float32List) {
        maskRaw = List.generate(
          SEG_SIZE,
          (y) => List.generate(
            SEG_SIZE,
            (x) => rawValue[y * SEG_SIZE + x].toDouble(),
          ),
        );
      } else {
        debugPrint("Beklenmeyen mask tipi: ${rawValue.runtimeType}");
        outputs?.forEach((e) => e?.release());
        return original;
      }
    } catch (e) {
      debugPrint("Mask okuma hatası: $e");
      outputs?.forEach((e) => e?.release());
      return original;
    }

    double maskSum = 0;
    for (var row in maskRaw) {
      for (var v in row) maskSum += v;
    }
    debugPrint("Mask toplam: $maskSum");
    debugPrint("Mask[160][160]: ${maskRaw[160][160]}");
    debugPrint(
      "Ön plan oranı: ${(maskSum / (SEG_SIZE * SEG_SIZE) * 100).toStringAsFixed(1)}%",
    );

    // Python'daki alpha_composite ile aynı mantık
    // arka plan siyah (0,0,0), ön plan * alpha
    final result = img.Image(
      width: original.width,
      height: original.height,
      numChannels: 3,
    );

    for (int y = 0; y < original.height; y++) {
      for (int x = 0; x < original.width; x++) {
        final maskX = (x * SEG_SIZE / original.width).round().clamp(
          0,
          SEG_SIZE - 1,
        );
        final maskY = (y * SEG_SIZE / original.height).round().clamp(
          0,
          SEG_SIZE - 1,
        );
        final alpha = maskRaw[maskY][maskX].clamp(0.0, 1.0);
        final p = original.getPixel(x, y);

        result.setPixel(
          x,
          y,
          img.ColorRgb8(
            (p.r * alpha).round().clamp(0, 255),
            (p.g * alpha).round().clamp(0, 255),
            (p.b * alpha).round().clamp(0, 255),
          ),
        );
      }
    }

    outputs?.forEach((e) => e?.release());
    return result;
  }

  void dispose() {
    _session?.release();
    _session = null;
  }
}
