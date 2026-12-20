class Validators {
  Validators._();

  static final _gmail = RegExp(r'^[a-z0-9._%+-]+@gmail\.com$');
  static final _password = RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,}$');
  static final _egPhone = RegExp(r'^01[0125]\d{8}$');

  static bool isGmail(String email) => _gmail.hasMatch(email.trim().toLowerCase());

  static String? gmail(String? v) =>
      isGmail(v ?? '') ? null : 'اكتب بريد Gmail صحيح (name@gmail.com)';

  static String? password(String? v) =>
      _password.hasMatch(v ?? '')
          ? null
          : 'لازم 8 أحرف على الأقل وفيها حروف وأرقام';

  static String? name(String? v) {
    final t = (v ?? '').trim();
    if (t.length < 3) return 'اكتب اسمك';
    if (RegExp(r'\d{6,}').hasMatch(normalizeDigits(t)) || t.contains('@')) {
      return 'اكتب اسمك بدون أرقام أو روابط';
    }
    return null;
  }

  static String? required(String? v) =>
      (v ?? '').trim().isEmpty ? 'مطلوب' : null;

  static String normalizeDigits(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = ar.indexOf(ch);
      b.write(i >= 0 ? '$i' : ch);
    }
    return b.toString();
  }

  static String normalizePhone(String v) =>
      normalizeDigits(v).replaceAll(RegExp(r'[\s\-]'), '');

  static bool isEgPhone(String v) => _egPhone.hasMatch(normalizePhone(v));

  static String? egPhone(String? v) =>
      isEgPhone(v ?? '') ? null : 'اكتب رقم موبايل مصري صحيح (01XXXXXXXXX)';

  static double? parsePrice(String? v) {
    final d = double.tryParse(normalizeDigits((v ?? '').trim()));
    return (d == null || d <= 0) ? null : d;
  }
}
