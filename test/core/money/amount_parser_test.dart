import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/amount_parser.dart';
import 'package:trip_wallet/core/money/money.dart';

void main() {
  Money? parse(String text, [String currency = 'EUR']) =>
      AmountParser.parse(text, currency).money;

  AmountError? errorOf(String text, [String currency = 'EUR']) =>
      AmountParser.parse(text, currency).error;

  group('AmountParser', () {
    test('reads whole amounts', () {
      expect(parse('12'), const Money(1200, 'EUR'));
    });

    test('reads a decimal point and a decimal comma', () {
      expect(parse('12.5'), const Money(1250, 'EUR'));
      expect(parse('12,50'), const Money(1250, 'EUR'));
    });

    test('reads grouping separators', () {
      expect(parse('1,234.50'), const Money(123450, 'EUR'));
      expect(parse('1.234,50'), const Money(123450, 'EUR'));
      expect(parse('1,234'), const Money(123400, 'EUR'));
      expect(parse('1 234,50'), const Money(123450, 'EUR'));
      expect(parse('1,234,567'), const Money(123456700, 'EUR'));
    });

    test('uses the decimals of the currency', () {
      expect(parse('12000', 'JPY'), const Money(12000, 'JPY'));
      expect(parse('1.250', 'KWD'), const Money(1250, 'KWD'));
    });

    test('rejects decimals a currency does not have', () {
      expect(errorOf('12.5', 'JPY'), AmountError.tooManyDecimals);
      expect(errorOf('12.345'), AmountError.tooManyDecimals);
    });

    test('accepts trailing zeros beyond the decimals', () {
      expect(parse('12.500'), const Money(1250, 'EUR'));
      expect(parse('300.00', 'JPY'), const Money(300, 'JPY'));
    });

    test('rejects empty, negative, zero and non numbers', () {
      expect(errorOf(''), AmountError.empty);
      expect(errorOf('   '), AmountError.empty);
      expect(errorOf('-5'), AmountError.notPositive);
      expect(errorOf('0'), AmountError.notPositive);
      expect(errorOf('0.00'), AmountError.notPositive);
      expect(errorOf('12a'), AmountError.notANumber);
      expect(errorOf('1..2'), AmountError.notANumber);
    });

    test('rejects amounts that are too large', () {
      expect(errorOf('99999999999999'), AmountError.tooLarge);
    });

    test('gives a readable message for each error', () {
      expect(
        AmountParser.messageFor(AmountError.tooManyDecimals, 'JPY'),
        'JPY has no decimal places',
      );
      expect(
        AmountParser.messageFor(AmountError.tooManyDecimals, 'EUR'),
        'EUR allows 2 decimal places',
      );
      expect(
        AmountParser.messageFor(AmountError.empty, 'EUR'),
        'Enter an amount',
      );
    });
  });
}
