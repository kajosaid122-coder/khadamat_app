import 'package:flutter_test/flutter_test.dart';
import 'package:khadamat/core/utils/money.dart';

void main() {
  test('egp formatting', () {
    expect(Money.egp(120), '120 ج');
    expect(Money.egp(120.5), '120.50 ج');
    expect(Money.egp(0), '0 ج');
  });

  test('display fee is 3% (server decides the real one)', () {
    expect(Money.ratePercent(), '3%');
    expect(Money.estimateFee(1000), 30);
    expect(Money.estimateFee(250), 7.5);
  });
}
