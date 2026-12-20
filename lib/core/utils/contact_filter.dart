import 'validators.dart';

class ContactFilter {
  ContactFilter._();

  static final _digitRun = RegExp(r'\d{6,}');
  static final _spacedDigits = RegExp(r'(?:\d[\s.\-_/]*){8,}');
  static final _email = RegExp(r'[\w.+-]+\s*@\s*[\w-]+');
  static final _link = RegExp(
    r'(https?:|www\.|wa\.me|t\.me|facebook\.com|fb\.com|instagram\.com|tiktok\.com)',
    caseSensitive: false,
  );
  static final _words = RegExp(
    r'(واتس|واتساب|whats\s*app|تليجرام|telegram)',
    caseSensitive: false,
  );

  static bool containsContact(String text) {
    final t = Validators.normalizeDigits(text);
    return _digitRun.hasMatch(t) ||
        _spacedDigits.hasMatch(t) ||
        _email.hasMatch(t) ||
        _link.hasMatch(t) ||
        _words.hasMatch(t);
  }
}
