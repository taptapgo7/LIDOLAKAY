import 'dart:ui';

class BoardCoordinates {
  static const List<Offset> globalTrack = [
    Offset(1, 6), Offset(2, 6), Offset(3, 6), Offset(4, 6), Offset(5, 6),
    Offset(6, 5), Offset(6, 4), Offset(6, 3), Offset(6, 2), Offset(6, 1), Offset(6, 0),
    Offset(7, 0), Offset(8, 0),
    Offset(8, 1), Offset(8, 2), Offset(8, 3), Offset(8, 4), Offset(8, 5),
    Offset(9, 6), Offset(10, 6), Offset(11, 6), Offset(12, 6), Offset(13, 6), Offset(14, 6),
    Offset(14, 7), Offset(14, 8),
    Offset(13, 8), Offset(12, 8), Offset(11, 8), Offset(10, 8), Offset(9, 8),
    Offset(8, 9), Offset(8, 10), Offset(8, 11), Offset(8, 12), Offset(8, 13), Offset(8, 14),
    Offset(7, 14), Offset(6, 14),
    Offset(6, 13), Offset(6, 12), Offset(6, 11), Offset(6, 10), Offset(6, 9),
    Offset(5, 8), Offset(4, 8), Offset(3, 8), Offset(2, 8), Offset(1, 8), Offset(0, 8),
    Offset(0, 7), Offset(0, 6),
  ];

  static const Map<String, int> colorStartOffset = {
    'RED': 0,
    'BLUE': 13,
    'YELLOW': 26,
    'GREEN': 39,
  };

  static const Map<String, List<Offset>> homeStretch = {
    'RED': [Offset(1, 7), Offset(2, 7), Offset(3, 7), Offset(4, 7), Offset(5, 7), Offset(6, 7)],
    'BLUE': [Offset(7, 1), Offset(7, 2), Offset(7, 3), Offset(7, 4), Offset(7, 5), Offset(7, 6)],
    'YELLOW': [Offset(13, 7), Offset(12, 7), Offset(11, 7), Offset(10, 7), Offset(9, 7), Offset(8, 7)],
    'GREEN': [Offset(7, 13), Offset(7, 12), Offset(7, 11), Offset(7, 10), Offset(7, 9), Offset(7, 8)],
  };

  static const Map<String, List<Offset>> baseSpots = {
    'RED': [Offset(1.8, 1.8), Offset(3.8, 1.8), Offset(1.8, 3.8), Offset(3.8, 3.8)],
    'BLUE': [Offset(10.8, 1.8), Offset(12.8, 1.8), Offset(10.8, 3.8), Offset(12.8, 3.8)],
    'YELLOW': [Offset(10.8, 10.8), Offset(12.8, 10.8), Offset(10.8, 12.8), Offset(12.8, 12.8)],
    'GREEN': [Offset(1.8, 10.8), Offset(3.8, 10.8), Offset(1.8, 12.8), Offset(3.8, 12.8)],
  };

  static const List<int> safeGlobalIndices = [0, 8, 13, 21, 26, 34, 39, 47];

  static Offset getGridPosition(String color, int pawnId, int relativePos) {
    if (relativePos < 0) {
      final spots = baseSpots[color] ?? baseSpots['RED']!;
      return spots[pawnId % 4];
    }
    if (relativePos <= 50) {
      final offset = colorStartOffset[color] ?? 0;
      final globalIdx = (offset + relativePos) % 52;
      return globalTrack[globalIdx];
    }
    final stretch = homeStretch[color] ?? homeStretch['RED']!;
    final stretchIdx = (relativePos - 51).clamp(0, stretch.length - 1);
    return stretch[stretchIdx];
  }
}