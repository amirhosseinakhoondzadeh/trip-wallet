import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/currency_units.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/core/money/money_format.dart';

void main() {
  group('CurrencyUnits', () {
    test('knows currencies without and with three decimals', () {
      expect(CurrencyUnits.decimalsFor('EUR'), 2);
      expect(CurrencyUnits.decimalsFor('JPY'), 0);
      expect(CurrencyUnits.decimalsFor('KRW'), 0);
      expect(CurrencyUnits.decimalsFor('KWD'), 3);
      expect(CurrencyUnits.factorFor('USD'), 100);
      expect(CurrencyUnits.factorFor('JPY'), 1);
    });
  });

  group('Money', () {
    test('adds and subtracts in the same currency', () {
      const a = Money(1050, 'EUR');
      const b = Money(250, 'EUR');
      expect(a + b, const Money(1300, 'EUR'));
      expect(a - b, const Money(800, 'EUR'));
    });

    test('refuses to mix currencies', () {
      expect(
        () => const Money(100, 'EUR') + const Money(100, 'USD'),
        throwsArgumentError,
      );
    });

    test('gives the major value for display', () {
      expect(const Money(1250, 'EUR').majorValue, 12.5);
      expect(const Money(1250, 'JPY').majorValue, 1250);
    });

    test('compares amounts', () {
      expect(const Money(1, 'EUR').compareTo(const Money(2, 'EUR')), -1);
      expect(const Money.zero('EUR').isZero, isTrue);
    });
  });

  group('MoneyFormat', () {
    test('formats with the symbol and the currency decimals', () {
      expect(MoneyFormat.format(const Money(123450, 'EUR')), '€1,234.50');
      expect(MoneyFormat.format(const Money(12000, 'JPY')), '¥12,000');
      expect(MoneyFormat.format(const Money(1900, 'USD')), r'$19.00');
      expect(MoneyFormat.format(const Money(3250, 'GBP')), '£32.50');
    });

    test('puts a space after word symbols', () {
      expect(MoneyFormat.format(const Money(1840, 'CHF')), 'CHF 18.40');
    });

    test('formats negative amounts', () {
      expect(MoneyFormat.format(const Money(-500, 'EUR')), '-€5.00');
    });

    test('writes plain amounts for form fields', () {
      expect(MoneyFormat.plain(const Money(123450, 'EUR')), '1234.50');
      expect(MoneyFormat.plain(const Money(5, 'EUR')), '0.05');
      expect(MoneyFormat.plain(const Money(12000, 'JPY')), '12000');
      expect(MoneyFormat.plain(const Money(1250, 'KWD')), '1.250');
    });
  });
}
