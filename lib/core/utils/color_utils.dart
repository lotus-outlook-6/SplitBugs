import 'package:flutter/material.dart';

class ColorUtils {
  static final List<Color> googleColors = [
    const Color(0xFF1A73E8), // Google Blue
    const Color(0xFFD93025), // Google Red
    const Color(0xFFF9AB00), // Google Yellow / Amber
    const Color(0xFF1E8E3E), // Google Green
    const Color(0xFF9334E6), // Google Purple
    const Color(0xFFE52592), // Google Pink
    const Color(0xFF12B5CB), // Google Teal / Cyan
    const Color(0xFFE8710A), // Google Orange
    const Color(0xFF5C6BC0), // Google Indigo
    const Color(0xFF00897B), // Deep Teal
    const Color(0xFF8E24AA), // Deep Purple
    const Color(0xFFD81B60), // Magenta
    const Color(0xFF0288D1), // Light Blue
    const Color(0xFF43A047), // Material Green
    const Color(0xFFFB8C00), // Material Orange
  ];

  static Color getColorForGroupType(String type) {
    switch (type.toLowerCase()) {
      case 'trip':
        return const Color(0xFF5C6BC0); // Indigo
      case 'home':
        return const Color(0xFF65A30D); // Green
      case 'couple':
        return const Color(0xFFDB2777); // Pink
      case 'other':
      default:
        return const Color(0xFFEA580C); // Orange
    }
  }

  static Color getColorForString(String text) {
    if (text.trim().isEmpty) return Colors.grey.shade400;
    
    // Hash code based on the first word for stability while typing
    final String firstWord = text.trim().split(' ')[0].toUpperCase();
    int hash = 0;
    for (int i = 0; i < firstWord.length; i++) {
      hash = 31 * hash + firstWord.codeUnitAt(i);
    }
    
    return googleColors[hash.abs() % googleColors.length];
  }

  static Color getColorForId(String id, {String? type}) {
    if (type != null && type.isNotEmpty) {
      return getColorForGroupType(type);
    }
    
    if (id.trim().isEmpty) return googleColors[0];
    
    int hash = 0;
    for (int i = 0; i < id.length; i++) {
      hash = 31 * hash + id.codeUnitAt(i);
    }
    
    return googleColors[hash.abs() % googleColors.length];
  }
}

