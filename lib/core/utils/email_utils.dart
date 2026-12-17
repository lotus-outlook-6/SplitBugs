class EmailUtils {
  static const List<String> allowedDomains = [
    '@gmail.com',
    '@yahoo.com',
    '@outlook.com',
    '@hotmail.com',
    '@icloud.com',
    '@aol.com',
    '@protonmail.com',
    '@proton.me',
    '@zoho.com',
  ];

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty || !trimmed.contains('@')) return false;
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0 || trimmed.contains(' ')) return false;
    final local = trimmed.substring(0, atIndex);
    if (!RegExp(r'^[\w\.\+\-]+$').hasMatch(local)) return false;
    final domain = trimmed.substring(atIndex).toLowerCase();
    return allowedDomains.contains(domain);
  }
}
