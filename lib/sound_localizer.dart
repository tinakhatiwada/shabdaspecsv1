import 'dart:typed_data';

class SoundLocalizer {
  // Max ITD samples at 16kHz for ~20cm mic spacing
  // Sound speed ~343m/s, 20cm apart = ~0.58ms = ~9 samples
  static const int _maxLag = 10;
  static const int _itdThreshold = 2; // samples below this = CENTER

  /// Takes raw left and right PCM byte arrays (int16 little-endian)
  /// Returns 'L', 'R', or 'C' (center)
  String computeDirection(Uint8List leftBytes, Uint8List rightBytes) {
    final List<int> left = _bytesToSamples(leftBytes);
    final List<int> right = _bytesToSamples(rightBytes);

    final int lag = _computeITD(left, right);

    if (lag < -_itdThreshold) return 'L';
    if (lag > _itdThreshold) return 'R';
    return 'C';
  }

  // Convert raw PCM bytes → int16 samples
  List<int> _bytesToSamples(Uint8List bytes) {
    final List<int> samples = [];
    final ByteData bd = ByteData.sublistView(bytes);
    for (int i = 0; i < bytes.length - 1; i += 2) {
      samples.add(bd.getInt16(i, Endian.little));
    }
    return samples;
  }

  // Cross-correlation ITD algorithm
  // Negative lag = sound arrived at LEFT mic first = sound from LEFT
  // Positive lag = sound arrived at RIGHT mic first = sound from RIGHT
  int _computeITD(List<int> left, List<int> right) {
    final int n = left.length;
    if (n == 0) return 0;

    int bestLag = 0;
    double bestCorr = double.negativeInfinity;

    for (int lag = -_maxLag; lag <= _maxLag; lag++) {
      double corr = 0;
      int count = 0;

      for (int i = _maxLag; i < n - _maxLag; i++) {
        final int j = i + lag;
        if (j >= 0 && j < n) {
          corr += left[i] * right[j].toDouble();
          count++;
        }
      }

      // Normalize
      if (count > 0) corr /= count;

      if (corr > bestCorr) {
        bestCorr = corr;
        bestLag = lag;
      }
    }

    return bestLag;
  }
}
