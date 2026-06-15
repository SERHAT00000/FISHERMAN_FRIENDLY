import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class MLService {
  Interpreter? _interpreter;
  static const int inputSize = 256;
  List<String> _labels = [];

  Future<void> initializeModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/balik_modeli224x224_temiz.tflite',
      );
      final labelsData = await rootBundle.loadString('assets/labels.txt');
      _labels = labelsData
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      debugPrint("TFLite Model Yüklendi!");
      debugPrint("  Giriş: $inputShape");
      debugPrint("  Çıkış: $outputShape");
    } catch (e) {
      debugPrint("TFLite Yükleme Hatası: $e");
    }
  }

  Future<Map<String, dynamic>> predict(File imageFile) async {
    if (_interpreter == null) {
      return {'fishName': 'Model Hazır Değil', 'confidenceScore': '0'};
    }
    try {
      final imageBytes = await imageFile.readAsBytes();
      img.Image? decoded = img.decodeImage(imageBytes);
      if (decoded == null) {
        return {'fishName': 'Resim okunamadı', 'confidenceScore': '0'};
      }

      img.Image originalImage;
      if (decoded.numChannels == 4) {
        originalImage = img.Image(
          width: decoded.width,
          height: decoded.height,
          numChannels: 3,
        );
        for (int y = 0; y < decoded.height; y++) {
          for (int x = 0; x < decoded.width; x++) {
            final p = decoded.getPixel(x, y);
            originalImage.setPixel(
              x,
              y,
              img.ColorRgb8(p.r.toInt(), p.g.toInt(), p.b.toInt()),
            );
          }
        }
        debugPrint("RGBA → RGB dönüşümü yapıldı");
      } else {
        originalImage = decoded;
      }

      final resizedImage = img.copyResize(
        originalImage,
        width: inputSize,
        height: inputSize,
      );

      var input = List.generate(
        1,
        (_) => List.generate(
          inputSize,
          (y) => List.generate(inputSize, (x) {
            final pixel = resizedImage.getPixel(x, y);
            return [
              (pixel.r.toDouble() / 127.5) - 1.0,
              (pixel.g.toDouble() / 127.5) - 1.0,
              (pixel.b.toDouble() / 127.5) - 1.0,
            ];
          }),
        ),
      );

      var output = List.generate(1, (_) => List.filled(_labels.length, 0.0));
      _interpreter!.run(input, output);

      final probabilities = output[0];
      double maxProb = 0;
      int maxIndex = 0;

      debugPrint("\n--- Tahmin Sonuçları ---");
      for (int i = 0; i < probabilities.length; i++) {
        debugPrint(
          "  ${_labels[i]}: %${(probabilities[i] * 100).toStringAsFixed(2)}",
        );
        if (probabilities[i] > maxProb) {
          maxProb = probabilities[i];
          maxIndex = i;
        }
      }
      debugPrint(
        "  En İyi Seçim: ${_labels[maxIndex]} (%${(maxProb * 100).toStringAsFixed(2)})",
      );

      if (maxProb < 0.40) {
        return {
          'fishName': 'Tanınamadı',
          'confidenceScore': (maxProb * 100).toStringAsFixed(1),
          'rawConfidence': maxProb,
          'isNotFish': true,
        };
      }

      return {
        'fishName': _labels[maxIndex],
        'confidenceScore': (maxProb * 100).toStringAsFixed(1),
        'rawConfidence': maxProb,
      };
    } catch (e) {
      debugPrint("Tahmin Hatası: $e");
      return {'fishName': 'Hata: $e', 'confidenceScore': '0'};
    }
  }

  void dispose() => _interpreter?.close();
}
