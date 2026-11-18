import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/exact_sum.dart';
import 'package:trip_wallet/core/money/money.dart';

void main() {
  test('rounds once at the end, not each term', () {
    // 1.00 USD at 1.004 is 1.004 EUR. Rounded one by one: 1.00 + 1.00.
    final sum = ExactSum('EUR')
      ..add(const Money(100, 'USD'), 1.004)
      ..add(const Money(100, 'USD'), 1.004);
    expect(sum.total(), const Money(201, 'EUR'));
  });

  test('half a minor unit rounds up', () {
    final sum = ExactSum('EUR')..add(const Money(50, 'USD'), 0.01);
    expect(sum.total(), const Money(1, 'EUR'));
  });

  test('knows the decimals of both currencies', () {
    // 3,070 JPY at 0.0057 EUR is 17.499 EUR.
    final toEuro = ExactSum('EUR')..add(const Money(3070, 'JPY'), 0.0057);
    expect(toEuro.total(), const Money(1750, 'EUR'));
    // 12.34 EUR at 175.72 JPY is 2168.3848 JPY.
    final toYen = ExactSum('JPY')..add(const Money(1234, 'EUR'), 175.72);
    expect(toYen.total(), const Money(2168, 'JPY'));
  });

  test('is exact where binary floating point is not', () {
    final sum = ExactSum('EUR');
    for (var i = 0; i < 10; i++) {
      sum.add(const Money(10, 'USD'), 1.15);
    }
    expect(sum.total(), const Money(115, 'EUR'));
  });

  test('reads rates written with an exponent', () {
    // 100,000.00 USD at 0.00001 is 1.00 EUR; Dart prints 1.0e-5 as "1e-5".
    final sum = ExactSum('EUR')..add(const Money(10000000, 'USD'), 1.0e-5);
    expect(sum.total(), const Money(100, 'EUR'));
  });

  test('an empty sum is zero', () {
    expect(ExactSum('CHF').total(), const Money(0, 'CHF'));
  });
}
