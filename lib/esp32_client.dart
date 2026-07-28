import 'dart:io';
import 'dart:async';

class Esp32Client {
  Socket? _socket;
  bool _connected = false;
  String? _ip;
  int? _port;

  // Connect to ESP32 command server on port 3334
  Future<void> connect(String ip, int port) async {
    _ip = ip;
    _port = port;

    // Retry loop — ESP32 might not be ready immediately
    for (int attempt = 1; attempt <= 5; attempt++) {
      try {
        _socket = await Socket.connect(
          ip,
          port,
        ).timeout(const Duration(seconds: 5));
        _connected = true;
        print("✅ Connected to ESP32 command server at $ip:$port");

        // Listen for disconnection so we can auto-reconnect
        _socket!.listen(
          (_) {}, // We don't expect data from ESP32 on this socket
          onDone: () {
            print("⚠️ ESP32 command connection closed");
            _connected = false;
          },
          onError: (e) {
            print("⚠️ ESP32 command socket error: $e");
            _connected = false;
          },
        );
        return;
      } catch (e) {
        print("ESP32 connect attempt $attempt failed: $e");
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    print("❌ ESP32 command server unreachable after 5 attempts");
  }

  // Auto-reconnect if disconnected
  Future<bool> _ensureConnected() async {
    if (_connected) return true;
    if (_ip == null || _port == null) return false;

    print("🔄 Auto-reconnecting to ESP32 command server...");
    try {
      _socket = await Socket.connect(
        _ip!,
        _port!,
      ).timeout(const Duration(seconds: 3));
      _connected = true;
      print("✅ Reconnected to ESP32 at $_ip:$_port");

      _socket!.listen(
        (_) {},
        onDone: () {
          print("⚠️ ESP32 command connection closed");
          _connected = false;
        },
        onError: (e) {
          print("⚠️ ESP32 command socket error: $e");
          _connected = false;
        },
      );
      return true;
    } catch (e) {
      print("❌ Reconnect failed: $e");
      return false;
    }
  }

  // Send Nepali text to ESP32 → OLED display
  void sendText(String text) async {
    if (!await _ensureConnected()) {
      print("❌ Cannot send text — not connected to ESP32");
      return;
    }
    try {
      final cmd = "T|$text\n";
      _socket?.write(cmd);
      print("📤 Sent to OLED: $text");
    } catch (e) {
      print("sendText error: $e");
      _connected = false;
    }
  }

  // Send sound direction to ESP32 → OLED
  void sendDirection(String dir) async {
    if (!await _ensureConnected()) return;
    try {
      _socket?.write("D|$dir\n");
      print("📤 Sent direction: $dir");
    } catch (e) {
      print("sendDirection error: $e");
      _connected = false;
    }
  }

  bool get isConnected => _connected;

  void dispose() {
    _socket?.destroy();
    _connected = false;
  }
}
