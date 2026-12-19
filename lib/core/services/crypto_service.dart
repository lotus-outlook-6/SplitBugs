import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Lightweight deterministic obfuscation + symmetric encryption helper for local credentials.
/// Encrypts sensitive values (`user_password`, `app_lock_passcode`) as `enc_v1:<token>`
/// so they are never stored in plaintext inside SharedPreferences / Storage Inspector.
class CryptoService {
  CryptoService._();

  static const String _prefix = 'enc_v1:';
  static const List<int> _masterKey = [
    0x53, 0x70, 0x6C, 0x69, 0x74, 0x73, 0x42, 0x75,
    0x67, 0x23, 0x32, 0x30, 0x32, 0x36, 0x21, 0x4B,
  ];

  static bool isEncrypted(String? value) {
    return value != null && value.startsWith(_prefix);
  }

  /// Encrypts [plainText] into `enc_v1:<base64url>` using a random salt + rotating stream cipher.
  static String encrypt(String plainText) {
    if (plainText.isEmpty) return '';
    if (isEncrypted(plainText)) return plainText;

    final rng = Random.secure();
    final salt = List<int>.generate(6, (_) => rng.nextInt(256));
    final data = utf8.encode(plainText);
    final cipher = Uint8List(salt.length + data.length);

    for (int i = 0; i < salt.length; i++) {
      cipher[i] = salt[i];
    }
    for (int i = 0; i < data.length; i++) {
      final k = _masterKey[i % _masterKey.length] ^ salt[i % salt.length] ^ ((i * 31) & 0xFF);
      cipher[salt.length + i] = data[i] ^ k;
    }
    return '$_prefix${base64UrlEncode(cipher)}';
  }

  /// Decrypts an `enc_v1:` string back into plaintext (or passes through legacy plaintext).
  static String decrypt(String? stored) {
    if (stored == null || stored.isEmpty) return '';
    if (!isEncrypted(stored)) return stored;

    try {
      final encoded = stored.substring(_prefix.length);
      final bytes = base64Url.decode(encoded);
      if (bytes.length <= 6) return '';
      final salt = bytes.sublist(0, 6);
      final plainBytes = Uint8List(bytes.length - 6);
      for (int i = 0; i < plainBytes.length; i++) {
        final k = _masterKey[i % _masterKey.length] ^ salt[i % salt.length] ^ ((i * 31) & 0xFF);
        plainBytes[i] = bytes[6 + i] ^ k;
      }
      return utf8.decode(plainBytes);
    } catch (_) {
      return '';
    }
  }

  /// Produces a deterministic 64-char hex digest hash string for visual inspection.
  static String digestHex(String plainText) {
    final bytes = utf8.encode('sb_salt_2026::$plainText');
    int h1 = 0x811c9dc5;
    int h2 = 0x9e3779b9;
    int h3 = 0x85ebca6b;
    int h4 = 0xc2b2ae35;
    for (final b in bytes) {
      h1 = ((h1 ^ b) * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 + (b * 131)) ^ (h1 >> 3)) & 0xFFFFFFFF;
      h3 = ((h3 * 33) ^ b ^ (h2 >> 5)) & 0xFFFFFFFF;
      h4 = ((h4 ^ (b * 17)) * 0x27d4eb2d) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}'
        '${h3.toRadixString(16).padLeft(8, '0')}'
        '${h4.toRadixString(16).padLeft(8, '0')}'
        '${((h1 ^ h3) & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0')}'
        '${((h2 ^ h4) & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0')}'
        '${((h1 + h4) & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0')}'
        '${((h2 + h3) & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0')}';
  }
}
