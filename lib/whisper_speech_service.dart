import 'dart:typed_data';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'model_config.dart';

// NepaliSTTModel — wraps sanskriitii/nepali-asr-wav2vec2-v2
// Temporary cloud inference backend during optimization phase

class WhisperSpeechService {
  final String modelToken = ModelConfig.modelToken;

  final List<int> _accumulator = [];
  static const int _chunkThreshold = 96000;
  static const double _silenceThreshold = 250.0;
  bool _isProcessing = false;

  Future<String?> processChunk(
    Uint8List leftBytes,
    Uint8List rightBytes,
  ) async {
    final Uint8List mono = _mixToMono(leftBytes, rightBytes);
    _accumulator.addAll(mono);

    if (_accumulator.length < _chunkThreshold) return null;
    if (_isProcessing) return null;

    final Uint8List pcm = Uint8List.fromList(_accumulator);
    _accumulator.clear();

    final double rms = _computeRMS(pcm);
    if (rms < _silenceThreshold) {
      print("Skipping silent chunk (RMS: ${rms.toStringAsFixed(0)})");
      return null;
    }

    final Uint8List wav = _addWavHeader(pcm);
    _isProcessing = true;
    try {
      final result = await _sendToSarvam(wav);

      // ── Hallucination filter ──────────────────────────────────────
      if (result != null && result.isNotEmpty) {
        final words = result.trim().split(' ');
        final unique = words.toSet();
        // If more than 4 words and all are the same word → hallucination
        if (words.length > 4 && unique.length == 1) {
          print("⚠️ Hallucination detected, skipping: $result");
          return null;
        }
        return result;
      }
      return null;
      // ─────────────────────────────────────────────────────────────
    } finally {
      _isProcessing = false;
    }
  }

  Uint8List _mixToMono(Uint8List leftBytes, Uint8List rightBytes) {
    final int sampleCount = leftBytes.length ~/ 2;
    final ByteData leftBd = ByteData.sublistView(leftBytes);
    final ByteData rightBd = ByteData.sublistView(rightBytes);
    final ByteData outBd = ByteData(sampleCount * 2);
    for (int i = 0; i < sampleCount; i++) {
      final int l = leftBd.getInt16(i * 2, Endian.little);
      final int r = rightBd.getInt16(i * 2, Endian.little);
      final int mixed = ((l + r) ~/ 2).clamp(-32768, 32767);
      outBd.setInt16(i * 2, mixed, Endian.little);
    }
    return outBd.buffer.asUint8List();
  }

  double _computeRMS(Uint8List pcmBytes) {
    final int sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount == 0) return 0;
    final ByteData bd = ByteData.sublistView(pcmBytes);
    double sumSquares = 0;
    for (int i = 0; i < sampleCount; i++) {
      final int s = bd.getInt16(i * 2, Endian.little);
      sumSquares += s * s;
    }
    return sqrt(sumSquares / sampleCount);
  }

  Uint8List _addWavHeader(Uint8List pcmData) {
    final int pcmSize = pcmData.length;
    final int totalSize = pcmSize + 44;
    final ByteData header = ByteData(44);
    final List<int> wav = List<int>.filled(totalSize, 0);

    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, totalSize - 8, Endian.little);
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, 16000, Endian.little);
    header.setUint32(28, 32000, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, pcmSize, Endian.little);

    for (int i = 0; i < 44; i++) wav[i] = header.getUint8(i);
    for (int i = 0; i < pcmSize; i++) wav[44 + i] = pcmData[i];
    return Uint8List.fromList(wav);
  }

  Future<String?> _sendToSarvam(Uint8List wavBytes) async {
    try {
      final uri = Uri.parse("https://api.sarvam.ai/speech-to-text");

      final request = http.MultipartRequest('POST', uri);
      request.headers['api-subscription-key'] = modelToken;
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          wavBytes,
          filename: 'audio.wav',
          contentType: MediaType('audio', 'wav'),
        ),
      );

      request.fields['model'] = 'saaras:v3';
      request.fields['language_code'] = 'ne-IN';
      request.fields['mode'] = 'transcribe';
      request.fields['with_timestamps'] = 'false';
      request.fields['with_disfluencies'] = 'false';

      print("📤 Running inference via nepali-asr-wav2vec2-v2...");
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      print("Sarvam status: ${response.statusCode}");
      print("Sarvam body: ${response.body}");

      if (response.statusCode == 200) {
        final body = response.body;
        final transcriptStart = body.indexOf('"transcript"');
        if (transcriptStart != -1) {
          final valueStart = body.indexOf('"', transcriptStart + 12) + 1;
          final valueEnd = body.indexOf('"', valueStart);
          if (valueStart > 0 && valueEnd > valueStart) {
            final text = body.substring(valueStart, valueEnd).trim();
            if (text.isNotEmpty) {
              print("✅ nepali-asr-wav2vec2 result: $text");
              return text;
            }
          }
        }
      } else {
        print("❌ Sarvam error ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      print("❌ Sarvam exception: $e");
    }
    return null;
  }
}
