import 'package:bank_app/api/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatMinor', () {
    test(
        'uses Indian digit grouping for rupees and international grouping otherwise',
        () {
      expect(formatMinor(12345678, 2, currency: 'INR'), '1,23,456.78 INR');
      expect(formatMinor(100000000, 2, currency: 'INR'), '10,00,000.00 INR');
      expect(formatMinor(12345678, 2, currency: 'USD'), '123,456.78 USD');
      expect(formatMinor(12345678, 2), '123,456.78');
    });

    test('handles small, zero, negative and zero-decimal amounts', () {
      expect(formatMinor(5, 2), '0.05');
      expect(formatMinor(0, 2), '0.00');
      expect(formatMinor(-2550, 2, currency: 'EUR'), '-25.50 EUR');
      expect(formatMinor(1500, 0, currency: 'JPY'), '1,500 JPY');
      expect(formatMinor(1234, 3, currency: 'KWD'), '1.234 KWD');
      expect(formatMinor(999, 2), '9.99');
      expect(formatMinor(100000, 2, currency: 'INR'), '1,000.00 INR');
      expect(formatMinor(12345678, 2, currency: 'INR', showCurrency: false),
          '1,23,456.78',
          reason: 'grouping follows the currency, the code is optional');
    });
  });

  group('parseMajor', () {
    test('turns plain amounts into minor units with no rounding errors', () {
      expect(parseMajor('250', 2), 25000);
      expect(parseMajor('250.5', 2), 25050);
      expect(parseMajor('250.50', 2), 25050);
      expect(parseMajor('0.01', 2), 1);
      expect(parseMajor(' 1,250.00 ', 2), 125000);
      expect(parseMajor('500', 0), 500);
      expect(parseMajor('1.234', 3), 1234);
      expect(
          parseMajor('0.10', 2), 10); // would be 9.99999... with floating point
      expect(parseMajor('19.99', 2), 1999);
    });

    test('refuses anything that is not a plain positive amount', () {
      for (final bad in [
        '',
        ' ',
        '.',
        '-5',
        '+5',
        '1e3',
        'abc',
        '1.234',
        '0',
        '0.00',
        '5.',
        '1..2',
        '12345678901234567',
        '१२३'
      ]) {
        expect(parseMajor(bad, 2), isNull, reason: 'input "$bad"');
      }
      expect(parseMajor('1.5', 0), isNull, reason: 'yen has no decimals');
    });
  });

  test('idempotency keys look like version-4 identifiers and differ', () {
    var seed = 7;
    int next(int max) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return seed % max;
    }

    final a = newIdempotencyKey(next);
    final b = newIdempotencyKey(next);
    final shape = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    expect(a, matches(shape));
    expect(b, matches(shape));
    expect(a, isNot(b));
  });
}
