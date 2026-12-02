import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:developer';
import 'package:smart_vision_assistant/config/theme.dart';
import 'package:smart_vision_assistant/core/services/tts_service.dart';
import 'package:smart_vision_assistant/ui/screens/camera_screen.dart';
import 'package:smart_vision_assistant/ui/screens/ocr_screen.dart';
import 'package:smart_vision_assistant/core/services/emergency_service.dart';
import 'package:smart_vision_assistant/ui/widgets/glass_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _requestInitialPermissions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ttsServiceProvider).speak(
          "Premium Vision system active. Front View is at the top. Text Reader is in middle. Help button is at bottom.");
    });
  }

  Future<void> _requestInitialPermissions() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ref.read(ttsServiceProvider).speak("Location services are disabled on your phone. Opening settings now.");
        await Geolocator.openLocationSettings();
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
    } catch (e) {
      log("Error requesting initial permissions: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppTheme.mainGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 30),
                Text("VISION", style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: AppTheme.primaryAccent,
                  shadows: [
                    Shadow(color: AppTheme.primaryAccent.withOpacity(0.5), blurRadius: 20),
                  ]
                )),
                Text("ASSISTANT", style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 40),

                // FRONT VIEW CARD
                Expanded(
                  flex: 2,
                  child: GlassCard(
                    color: AppTheme.primaryAccent,
                    onTap: () {
                      ref.read(ttsServiceProvider).speak("Opening Camera.");
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const CameraScreen()));
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(Icons.visibility_rounded, color: AppTheme.primaryAccent, size: 64),
                        const SizedBox(height: 12),
                        Text("FRONT VIEW", style: Theme.of(context).textTheme.displayMedium, textAlign: TextAlign.center),
                        const Text("AI Scene Description", style: TextStyle(color: Colors.white70), textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ROW FOR OCR AND SOS
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      // TEXT READER
                      Expanded(
                        child: GlassCard(
                          color: AppTheme.secondaryAccent,
                          onTap: () {
                            ref.read(ttsServiceProvider).speak("Opening Text Reader.");
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const OcrScreen()));
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.text_fields_rounded, color: AppTheme.secondaryAccent, size: 40),
                              const SizedBox(height: 8),
                              const Text("READ TEXT", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // EMERGENCY SOS
                      Expanded(
                        child: GlassCard(
                          color: AppTheme.errorAccent,
                          opacity: 0.2,
                          onTap: () async {
                            ref.read(ttsServiceProvider).speak("Emergency Protocol Triggered.");
                            final emergencyService = EmergencyService();
                            await emergencyService.makeCall("911");
                            await emergencyService.sendSMSWithLocation("911");
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.sos_rounded, color: AppTheme.errorAccent, size: 40),
                              const SizedBox(height: 8),
                              Text("S.O.S", style: TextStyle(color: AppTheme.errorAccent, fontWeight: FontWeight.w900, fontSize: 22)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
