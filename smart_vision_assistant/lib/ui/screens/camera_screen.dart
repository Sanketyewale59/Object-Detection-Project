import 'dart:io';
import 'dart:developer';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:smart_vision_assistant/config/theme.dart';
import 'package:smart_vision_assistant/core/services/tts_service.dart';
import 'package:smart_vision_assistant/ui/widgets/glass_card.dart';

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> with SingleTickerProviderStateMixin {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isProcessing = false;
  String _statusText = "Ready to scan surroundings.";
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
      _controller = CameraController(_cameras.first, ResolutionPreset.medium, enableAudio: false);
      await _controller!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      log("Camera error: $e");
    }
  }

  Future<String> _getCurrentAddress() async {
    try {
      // 1. Check if service is enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return "Please turn on GPS in your phone settings.";

      // 2. Check and Request Permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return "Location permission denied.";
      }

      if (permission == LocationPermission.deniedForever) {
        return "Location permission permanently denied.";
      }

      // 3. Get Position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 15),
      );
      log("GPS Sync: Lat ${position.latitude}, Lon ${position.longitude}");

      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        String address = "You are near ${place.street ?? place.name}";
        if (place.locality != null) address += ", ${place.locality}";
        return address;
      }
      return "Location found, but specific address is unavailable.";
    } catch (e) {
      log("Geocoding error: $e");
    }
    return "";
  }

  Future<void> _captureAndDetect() async {
    if (_isProcessing) return;
    HapticFeedback.heavyImpact();
    ref.read(ttsServiceProvider).speak("Analyzing scene and finding location...");

    try {
      setState(() {
        _isProcessing = true;
        _statusText = "AI is thinking...";
      });

      // 1. Start processes
      final captureFuture = _controller!.takePicture();
      final addressFuture = _getCurrentAddress();

      // 2. Wait for Image and do AI Inference immediately
      final XFile photo = await captureFuture;
      final bytes = await File(photo.path).readAsBytes();
      final prompt = TextPart("Describe this image concisely in one short sentence for a blind person. No chat.");
      final response = await _model.generateContent([Content.multi([prompt, DataPart('image/jpeg', bytes)])]);

      String sceneText = response.text?.replaceAll('*', '').trim() ?? "I cannot see clearly.";
      
      // 3. Now wait for the address (with a reasonable limit for this interaction)
      // We already started addressFuture at the beginning, so we just await it here.
      final String locationText = await addressFuture;

      // 4. Combined Final Speech (Safe for full playback)
      String finalSpeech = sceneText;
      if (locationText.isNotEmpty) {
        finalSpeech += " $locationText";
      }

      if (mounted) {
        setState(() { _statusText = finalSpeech; });
        await ref.read(ttsServiceProvider).speak(finalSpeech);
      }

      final file = File(photo.path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      log("Error: $e");
      setState(() { _statusText = "AI Error. Try again."; });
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

          // Glassy Status Overlay
          Positioned(
            top: 50, left: 20, right: 20,
            child: GlassCard(
              blur: 10,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Text(
                _statusText,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ),
          ),

          // PULSING AI ORB
          Center(
            child: GestureDetector(
              onTap: _captureAndDetect,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 220, height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryAccent.withOpacity(0.3 * _pulseController.value),
                          blurRadius: 40 * _pulseController.value,
                        ),
                      ],
                      gradient: RadialGradient(
                        colors: [
                          _isProcessing ? Colors.white : AppTheme.primaryAccent.withOpacity(0.8),
                          AppTheme.primaryAccent.withOpacity(0.1),
                        ],
                      ),
                      border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_isProcessing ? Icons.sync : Icons.auto_awesome, color: Colors.white, size: 60),
                          const SizedBox(height: 10),
                          Text(
                            _isProcessing ? "PROCESSING" : "SCAN NOW",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          Positioned(
            bottom: 40, left: 20,
            child: FloatingActionButton(
              backgroundColor: AppTheme.glassWhite,
              onPressed: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
