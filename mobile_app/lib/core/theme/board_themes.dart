import 'package:flutter/material.dart';

class BoardThemeConfig {
  final String id;
  final String name;
  final String subtitle;
  final Color boardBackground;
  final Color tileFill;
  final Color gridBorder;
  final Color safeTileColor;
  final Color redColor;
  final Color blueColor;
  final Color yellowColor;
  final Color greenColor;
  final Color frameBorderColor;

  const BoardThemeConfig({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.boardBackground,
    required this.tileFill,
    required this.gridBorder,
    required this.safeTileColor,
    required this.redColor,
    required this.blueColor,
    required this.yellowColor,
    required this.greenColor,
    required this.frameBorderColor,
  });
}

class BoardThemes {
  static const List<BoardThemeConfig> all = [
    BoardThemeConfig(
      id: 'royal_blue',
      name: 'Klasik Royal (Logo)',
      subtitle: 'Koulè ofisyèl Lido Lakay ak kad Lò',
      boardBackground: Color(0xFF0D2B6B),
      tileFill: Color(0xFFFFFFFF),
      gridBorder: Color(0xFFB0BEC5),
      safeTileColor: Color(0xFFE3F2FD),
      redColor: Color(0xFFE52521),
      blueColor: Color(0xFF1E88E5),
      yellowColor: Color(0xFFFFC107),
      greenColor: Color(0xFF10A34A),
      frameBorderColor: Color(0xFFFFD700),
    ),
    BoardThemeConfig(
      id: 'vip_gold_black',
      name: 'Nwa & Lò VIP',
      subtitle: 'Tablo liksye pou gwo paryaj',
      boardBackground: Color(0xFF121212),
      tileFill: Color(0xFF242424),
      gridBorder: Color(0xFF424242),
      safeTileColor: Color(0xFF3A2F0B),
      redColor: Color(0xFFFF3B30),
      blueColor: Color(0xFF0A84FF),
      yellowColor: Color(0xFFFFD60A),
      greenColor: Color(0xFF30D158),
      frameBorderColor: Color(0xFFFFD700),
    ),
    BoardThemeConfig(
      id: 'traditional_wood',
      name: 'Bwa Tradisyonèl Lakay',
      subtitle: 'Stil tablo lido an bwa natirèl',
      boardBackground: Color(0xFF5D3A1A),
      tileFill: Color(0xFFFDF5E6),
      gridBorder: Color(0xFFA1887F),
      safeTileColor: Color(0xFFFFECB3),
      redColor: Color(0xFFC62828),
      blueColor: Color(0xFF1565C0),
      yellowColor: Color(0xFFF9A825),
      greenColor: Color(0xFF2E7D32),
      frameBorderColor: Color(0xFFD7A86E),
    ),
    BoardThemeConfig(
      id: 'caribbean_ocean',
      name: 'Lanmè Karayib',
      subtitle: 'Ble tikwaz fre ak koulè klere',
      boardBackground: Color(0xFF004D61),
      tileFill: Color(0xFFF0FAFC),
      gridBorder: Color(0xFF80DEEA),
      safeTileColor: Color(0xFFB2EBF2),
      redColor: Color(0xFFFF5252),
      blueColor: Color(0xFF0091EA),
      yellowColor: Color(0xFFFFD740),
      greenColor: Color(0xFF00C853),
      frameBorderColor: Color(0xFF4DD0E1),
    ),
  ];

  static BoardThemeConfig byId(String id) {
    return all.firstWhere((t) => t.id == id, orElse: () => all.first);
  }
}