import 'package:flutter/material.dart';
import 'dart:typed_data';

import 'audio_server.dart';
import 'esp32_client.dart';
import 'whisper_speech_service.dart';
import 'sound_localizer.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AudioServer audioServer = AudioServer();
  final Esp32Client esp32Client = Esp32Client();
  final WhisperSpeechService speechService = WhisperSpeechService();
  final SoundLocalizer localizer = SoundLocalizer();

  bool isListening = false;
  String subtitle = "START थिच्नुहोस्";
  String statusMessage = "Initializing...";
  String _lastDirection = 'C'; // Track last sent direction to avoid spam
  DateTime _lastDirectionTime = DateTime.now(); // Throttle direction updates

  @override
  void initState() {
    super.initState();
    initSystem();
  }

  Future<void> initSystem() async {
    try {
      // Connect to ESP32 command server on port 3334
      // ESP32's actual IP from Serial Monitor
      setState(() => statusMessage = "Connecting to ESP32...");
      await esp32Client.connect("10.97.10.229", 3334);

      if (esp32Client.isConnected) {
        setState(() => statusMessage = "ESP32 connected ✅");
      } else {
        setState(() {
          statusMessage = "ESP32 unreachable ❌";
          subtitle = "ESP32 जडान भएन";
        });
      }

      // Start listening for audio from ESP32 on port 3333
      audioServer.start((Uint8List leftAudio, Uint8List rightAudio) async {
        if (!isListening) return;

        // Sound localization on Dart side
        final String dir = localizer.computeDirection(leftAudio, rightAudio);
        // Only send direction when it changes AND at most every 200ms
        // to prevent OLED flicker from rapid L/R oscillation
        final now = DateTime.now();
        if (dir != 'C' &&
            dir != _lastDirection &&
            now.difference(_lastDirectionTime).inMilliseconds > 200) {
          _lastDirection = dir;
          _lastDirectionTime = now;
          esp32Client.sendDirection(dir);
        }

        // Speech recognition via Groq Whisper
        try {
          final String? text = await speechService.processChunk(
            leftAudio,
            rightAudio,
          );

          if (text != null && text.isNotEmpty) {
            setState(() {
              subtitle = text;
            });
            esp32Client.sendText(text);
          }
        } catch (e) {
          print("Speech processing error: $e");
        }
      });

      setState(() => statusMessage = "Ready");
    } catch (e) {
      print("initSystem error: $e");
      setState(() {
        statusMessage = "Error: $e";
        subtitle = "Error initializing";
      });
    }
  }

  void startListening() {
    setState(() {
      isListening = true;
      subtitle = "सुन्दैछ...";
    });
  }

  void stopListening() {
    setState(() {
      isListening = false;
      subtitle = "बन्द गरिएको";
    });
  }

  @override
  void dispose() {
    audioServer.dispose();
    esp32Client.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("ShabdaSpecs"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Nepali Smart Hearing Glass",
                style: TextStyle(fontSize: 22, color: Colors.white70),
              ),

              const SizedBox(height: 10),

              // ── Status indicator ──
              Text(
                statusMessage,
                style: TextStyle(
                  fontSize: 12,
                  color: statusMessage.contains("✅")
                      ? Colors.greenAccent
                      : statusMessage.contains("❌")
                          ? Colors.redAccent
                          : Colors.white38,
                ),
              ),

              const SizedBox(height: 30),

              Container(
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, color: Colors.white),
                  ),
                ),
              ),

              const SizedBox(height: 50),

              isListening
                  ? ElevatedButton(
                      onPressed: stopListening,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 15,
                        ),
                      ),
                      child: const Text("STOP", style: TextStyle(fontSize: 18)),
                    )
                  : ElevatedButton(
                      onPressed: startListening,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 15,
                        ),
                      ),
                      child: const Text(
                        "START",
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
