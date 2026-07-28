import 'dart:io';
import 'dart:typed_data';

class AudioServer {
  ServerSocket? _server;

  // Callback delivers separated left and right channel audio
  void start(Function(Uint8List left, Uint8List right) onAudio) async {
    _server = await ServerSocket.bind(InternetAddress.anyIPv4, 3333);
    print("Audio server running on port 3333");

    _server!.listen((Socket client) {
      print("ESP32 connected");

      // Buffer to accumulate incoming bytes
      // ESP32 sends interleaved [L0,R0,L1,R1,...] int16 samples
      List<int> accumulator = [];

      client.listen(
        (Uint8List data) {
          accumulator.addAll(data);

          // Process only complete int16 stereo pairs (4 bytes each: 2 left + 2 right)
          int completeBytes = (accumulator.length ~/ 4) * 4;
          if (completeBytes == 0) return;

          List<int> chunk = accumulator.sublist(0, completeBytes);
          accumulator = accumulator.sublist(completeBytes);

          // Split interleaved [L,R,L,R...] into separate left[] and right[]
          int sampleCount = completeBytes ~/ 4; // number of stereo pairs
          ByteData bd = ByteData.sublistView(Uint8List.fromList(chunk));

          List<int> leftBytes = [];
          List<int> rightBytes = [];

          for (int i = 0; i < sampleCount; i++) {
            int offset = i * 4;
            // Each int16 = 2 bytes, little endian
            leftBytes.add(bd.getUint8(offset));
            leftBytes.add(bd.getUint8(offset + 1));
            rightBytes.add(bd.getUint8(offset + 2));
            rightBytes.add(bd.getUint8(offset + 3));
          }

          onAudio(
            Uint8List.fromList(leftBytes),
            Uint8List.fromList(rightBytes),
          );
        },
        onDone: () => print("ESP32 disconnected"),
        onError: (e) => print("Socket error: $e"),
      );
    });
  }

  void dispose() {
    _server?.close();
  }
}
