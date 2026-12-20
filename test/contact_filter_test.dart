import 'package:flutter_test/flutter_test.dart';
import 'package:khadamat/core/utils/contact_filter.dart';

void main() {
  group('ContactFilter blocks contact details', () {
    for (final text in [
      '01012345678',
      'كلمني على ٠١٠١٢٣٤٥٦٧٨',
      '0 1 0 1 2 3 4 5 6 7 8',
      '010-1234-5678',
      'ابعتلي على ahmed@gmail.com',
      'wa.me/201012345678',
      'https://example.com',
      'www.example.com',
      'كلمني واتساب',
      'telegram me',
    ]) {
      test(text, () => expect(ContactFilter.containsContact(text), isTrue));
    }
  });

  group('ContactFilter lets normal talk through', () {
    for (final text in [
      'السعر 500 جنيه لليوم',
      'هاجي الساعة 5 ونص',
      'عندك مثقاب كهربا؟',
      'محتاج سباك بكرة الصبح',
      'من 10 ل 20 متر',
    ]) {
      test(text, () => expect(ContactFilter.containsContact(text), isFalse));
    }
  });
}
