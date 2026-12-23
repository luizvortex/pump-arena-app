import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/camera/device_photo_camera.dart';
import '../domain/food.dart';
import '../domain/food_labels.dart';

/// Câmera traseira + ML Kit com o modelo de pratos do Google, tudo no
/// aparelho.
class DeviceFoodCamera extends DevicePhotoCamera<Set<Food>> {
  DeviceFoodCamera() : super(CameraLensDirection.back);

  static const _model = 'assets/food/aiy_food_v1.tflite';
  static const _names = 'assets/food/aiy_food_v1_labels.txt';

  ImageLabeler? _labeler;

  @override
  Future<Set<Food>?> read(File photo) async {
    final labeler = _labeler ??= ImageLabeler(
      options: LocalLabelerOptions(
        modelPath: await _modelPath(),
        confidenceThreshold: FoodLabels.minConfidence,
      ),
    );
    final names = (await rootBundle.loadString(_names)).split('\n');
    final labels = await labeler.processImage(InputImage.fromFile(photo));
    return FoodLabels.read([
      // O modelo pode devolver códigos no lugar dos nomes; a posição não muda.
      for (final l in labels)
        if (l.index >= 0 && l.index < names.length)
          (name: names[l.index], confidence: l.confidence),
    ]);
  }

  /// O ML Kit só lê o modelo de um arquivo, então ele é copiado uma vez.
  static Future<String> _modelPath() async {
    final folder = await getApplicationSupportDirectory();
    final file = File('${folder.path}/${_model.split('/').last}');
    final data = await rootBundle.load(_model);
    if (!file.existsSync() || await file.length() != data.lengthInBytes) {
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return file.path;
  }

  @override
  Future<void> dispose() async {
    await super.dispose();
    await _labeler?.close();
  }
}
