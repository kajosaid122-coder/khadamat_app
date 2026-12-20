import 'package:flutter_test/flutter_test.dart';
import 'package:khadamat/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('gmail only', () {
      expect(Validators.gmail('ahmed@gmail.com'), isNull);
      expect(Validators.gmail(' Ahmed.Ali+1@Gmail.com '), isNull);
      expect(Validators.gmail('ahmed@yahoo.com'), isNotNull);
      expect(Validators.gmail('ahmed@gmail.co'), isNotNull);
      expect(Validators.gmail(''), isNotNull);
    });

    test('password needs 8+ chars with letters and digits', () {
      expect(Validators.password('abc12345'), isNull);
      expect(Validators.password('abcdefgh'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('ab12'), isNotNull);
    });

    test('egyptian phone, English or Arabic digits', () {
      expect(Validators.isEgPhone('01012345678'), isTrue);
      expect(Validators.isEgPhone('٠١٢١٢٣٤٥٦٧٨'), isTrue);
      expect(Validators.isEgPhone('0101 234 5678'), isTrue);
      expect(Validators.isEgPhone('01312345678'), isFalse);
      expect(Validators.isEgPhone('0101234567'), isFalse);
      expect(Validators.isEgPhone('+201012345678'), isFalse);
    });

    test('name: 3+ chars, no phone numbers or e-mails', () {
      expect(Validators.name('أحمد علي'), isNull);
      expect(Validators.name('ab'), isNotNull);
      expect(Validators.name('أحمد 01012345678'), isNotNull);
      expect(Validators.name('احمد ٠١٠١٢٣٤٥٦٧٨'), isNotNull);
      expect(Validators.name('ahmed@x'), isNotNull);
    });

    test('price must be a positive number', () {
      expect(Validators.parsePrice('150'), 150);
      expect(Validators.parsePrice('١٥٠'), 150);
      expect(Validators.parsePrice('0'), isNull);
      expect(Validators.parsePrice('-5'), isNull);
      expect(Validators.parsePrice('abc'), isNull);
      expect(Validators.parsePrice(null), isNull);
    });
  });
}
