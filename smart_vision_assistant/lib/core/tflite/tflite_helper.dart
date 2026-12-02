import 'dart:developer';
import 'package:tflite_flutter/tflite_flutter.dart';

class TFLiteHelper {
  Interpreter? _interpreter;

  Future<void> loadModel() async {
    try {
      // User must place model at assets/models/yolov8_optimized.tflite
      _interpreter = await Interpreter.fromAsset('assets/models/yolov8_optimized.tflite');
      log("Model loaded successfully.");
    } catch (e) {
      log("Failed to load model: $e");
      // Handle missing model silently or with logs
    }
  }

  List<dynamic> runInference(dynamic inputData) {
    if (_interpreter == null) {
      log("Interpreter is entirely null, ensure model is loaded");
      return [];
    }
    
    // Set up correct input/output shapes for your specific quantized model
    // This is placeholder logic as the exact model dimensions (e.g. [1, 640, 640, 3]) 
    // are dependent on what the developer puts in the assets.
    
    var outputShape = _interpreter!.getOutputTensor(0).shape;
    var outputData = List.filled(outputShape.reduce((a, b) => a * b), 0).reshape(outputShape);
    
    try {
      _interpreter!.run(inputData, outputData);
      return outputData;
    } catch (e) {
      log("Error during inference: $e");
      return [];
    }
  }

  void close() {
    _interpreter?.close();
  }
}
