import 'dart:math' as math;
import 'package:flutter/material.dart';

class ColorUtils {
  // Exact Google Account / Gmail default profile picture avatar colors
  static const List<Color> googleColors = [
    Color(0xFFE53935), // Red
    Color(0xFFC1175C), // Crimson Rose (Pink 700)
    Color(0xFFEC417A), // Neon Pink (Pink 400)
    Color(0xFF7B1FA2), // Royal Purple (Purple 700)
    Color(0xFFAA47BD), // Deep Orchid (Purple 400)
    Color(0xFF5D6AC0), // Indigo Blue (Indigo 400/500)
    Color(0xFF1E88E5), // Blue 600
    Color(0xFF0388D2), // Sky Blue (Light Blue 700)
    Color(0xFF00579B), // Navy (Blue 900)
    Color(0xFF0098A7), // Teal Blue (Cyan 700)
    Color(0xFF00897B), // Deep Teal (Teal 700)
    Color(0xFF004D40), // Forest Green (Teal 900)
    Color(0xFF388E3C), // Material Green (Green 700)
    Color(0xFF68A039), // Leaf Green (Light Green 700)
    Color(0xFF34691E), // Olive Green (Light Green 900)
    Color(0xFFFBC02D), // Amber / Yellow 700
    Color(0xFFFB8C00), // Orange 600
    Color(0xFFF4511E), // Deep Orange 600
    Color(0xFFBE360B), // Brick Red (Deep Orange 900)
    Color(0xFF8C6E63), // Taupe Brown (Brown 500)
    Color(0xFF455A65), // Charcoal Blue (Blue Grey 700)
    Color(0xFF77919D), // Slate Gray
  ];

  static Color getRandomColor() {
    final random = math.Random();
    return googleColors[random.nextInt(googleColors.length)];
  }

  static Color getColorForString(String text) {
    if (text.trim().isEmpty) return googleColors[0];
    
    int hash = 0;
    // Hash string in lowercase for stability and 32-bit bitwise math
    final cleanText = text.trim().toLowerCase();
    for (int i = 0; i < cleanText.length; i++) {
      hash = (31 * hash + cleanText.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    
    return googleColors[hash % googleColors.length];
  }

  static Color getColorForId(String id, {String? type, String? name}) {
    if (name != null && name.trim().isNotEmpty) {
      return getColorForString(name);
    }
    if (id.trim().isEmpty) return googleColors[0];
    return getColorForString(id);
  }

  static Color getColorForGroupType(String type) {
    return getColorForString(type);
  }
}

