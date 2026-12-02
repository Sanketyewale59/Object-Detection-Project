import 'dart:io';
import 'dart:developer';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:smart_vision_assistant/config/theme.dart';
import 'package:smart_vision_assistant/core/services/tts_service.dart';
import 'package:smart_vision_assistant/ui/widgets/glass_card.dart';

class OcrScreen extends ConsumerStatefulWidget {
  const OcrScreen({super.key});

  @override
  ConsumerState<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends ConsumerState<OcrScreen> with SingleTickerProviderStateMixin {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isProcessing = false;
  String _statusText = "Tap Center to Read Text.";
  String _detectedText = "";
  late AnimationController _pulseController;

  late final GenerativeModel _model;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _model = GenerativeModel(
      model: 'gemini-flash-lite-latest',
      apiKey: 'AIzaSyDZmdxExgixJ7xPyUpUAKxVu9l4CTdY30E',
    );
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;
      _controller = CameraController(
        _cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await _controller!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      log("Camera Initialization Error: $e");
    }
  }

  Future<void> _captureAndReadText() async {
    if (_isProcessing || _controller == null || !_controller!.value.isInitialized) return;

    HapticFeedback.mediumImpact();
    ref.read(ttsServiceProvider).speak("Scanning for text...");

    try {
      setState(() {
        _isProcessing = true;
        _statusText = "AI is scanning...";
      });

      // Small delay for camera focus stability
      await Future.delayed(const Duration(milliseconds: 500));
      
      final XFile photo = await _controller!.takePicture();
      final bytes = await File(photo.path).readAsBytes();
      
      final prompt = TextPart("Extract all text from this image precisely. Only return the text found. If no text exists, say 'No text found'.");
      final response = await _model.generateContent([Content.multi([prompt, DataPart('image/jpeg', bytes)])]);

      String text = response.text?.trim() ?? "No text found.";
      if (mounted) {
        ref.read(ttsServiceProvider).speak(text);
        setState(() {
          _statusText = "Scan Complete.";
          _detectedText = text;
        });
      }
      final file = File(photo.path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      log("OCR Error Detail: $e");
      setState(() { _statusText = "Error: ${e.toString().split(':').last}"; });
    } finally {
      if (mounted) setState(() { _isProcessing = false; });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          if (_controller != null && _controller!.value.isInitialized)
            SizedBox.expand(child: CameraPreview(_controller!))
          else
            Container(color: AppTheme.bgDark),

          // Status Banner
          Positioned(
            top: 50, left: 20, right: 20,
            child: GlassCard(
              blur: 8,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Text(_statusText, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            ),
          ),

          // RESULTS GLASS BOX
          if (_detectedText.isNotEmpty)
            Positioned(
              top: 120, left: 20, right: 20,
              child: GlassCard(
                opacity: 0.15,
                blur: 12,
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: SingleChildScrollView(child: Text(_detectedText, style: const TextStyle(color: Colors.white, fontSize: 16))),
                ),
              ),
            ),

          // GLOWING READ BUTTON
          Center(
            child: GestureDetector(
              onTap: _captureAndReadText,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 200, height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.secondaryAccent.withOpacity(0.3 * _pulseController.value),
                          blurRadius: 40 * _pulseController.value,
                        ),
                      ],
                      gradient: RadialGradient(
                        colors: [
                          _isProcessing ? Colors.white : AppTheme.secondaryAccent.withOpacity(0.7),
                          AppTheme.secondaryAccent.withOpacity(0.05),
                        ],
                      ),
                      border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_isProcessing ? Icons.sync : Icons.text_snippet_rounded, color: Colors.white, size: 55),
                          const SizedBox(height: 8),
                          Text(_isProcessing ? "SCANNING" : "READ TEXT", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // BACK BUTTON
          Positioned(
            bottom: 40, left: 20,
            child: FloatingActionButton(
              backgroundColor: AppTheme.glassWhite,
              onPressed: () => Navigator.pop(context),
              child: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
