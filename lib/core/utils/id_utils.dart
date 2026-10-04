import 'dart:math';

class IdUtils {
  /// Generates a clean URL slug using only the first 5 words of the group name
  /// followed by a short unique suffix.
  /// Example: "lets see what we get if we type..." -> "lets-see-what-we-get-8f2a"
  static String generateGroupId(String name) {
    // 1. Take only the first 5 words
    final first5Words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(5)
        .join(' ');

    // 2. Convert to lowercase, replace non-alphanumeric characters with hyphens
    String slug = first5Words
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');

    // Fallback if name is empty or only contains special characters / emojis
    if (slug.isEmpty) {
      slug = 'group';
    }

    // Sanity limit to avoid excessively long individual words
    if (slug.length > 50) {
      slug = slug.substring(0, 50).replaceAll(RegExp(r'-+$'), '');
    }

    // 3. Generate a 4-character random alphanumeric suffix (avoiding 0, 1, o, l)
    final suffix = _randomSuffix(4);

    return '$slug-$suffix';
  }

  static String _randomSuffix(int length) {
    const chars = '23456789abcdefghjkmnpqrstuvwxyz';
    final rand = Random();
    return List.generate(length, (_) => chars[rand.nextInt(chars.length)]).join();
  }
}
