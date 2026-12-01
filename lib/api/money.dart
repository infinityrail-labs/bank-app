/// Money is always an integer in the smallest unit of a currency (paise for INR): 25000 = 250.00.
/// These helpers turn it into text and back without ever using floating point.
library;

/// 1234567 paise -> "12,345.67". INR uses Indian digit grouping (1,23,456.00).
/// With [showCurrency] false the code is used only to choose the grouping, so a statement line and a
/// balance in the same account always group digits the same way.
String formatMinor(int minor, int digits,
    {String? currency, bool showCurrency = true}) {
  final negative = minor < 0;
  final abs = minor.abs();
  final scale = _pow10(digits);
  final whole = (abs ~/ scale).toString();
  final fraction =
      digits == 0 ? '' : '.${(abs % scale).toString().padLeft(digits, '0')}';
  final text = '${_group(whole, indian: currency == 'INR')}$fraction';
  return '${negative ? '-' : ''}$text${currency == null || !showCurrency ? '' : ' $currency'}';
}

/// "250.5" -> 25050. Returns null for anything that is not a plain positive amount with at most
/// [digits] decimals (so "1e3", "-5", "1.234" for paise, "", "." and "1,5" are all refused).
int? parseMajor(String input, int digits) {
  final text = input.trim().replaceAll(',', '');
  final match = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(text);
  if (match == null) return null;
  final whole = match.group(1)!;
  final fraction = match.group(2) ?? '';
  if (fraction.length > digits) return null;
  if (whole.length > 15) {
    return null; // far beyond any real amount, and safe for a 64-bit integer
  }
  final padded = fraction.padRight(digits, '0');
  final value = int.parse(whole) * _pow10(digits) +
      (padded.isEmpty ? 0 : int.parse(padded));
  return value > 0 ? value : null;
}

int _pow10(int n) {
  var result = 1;
  for (var i = 0; i < n; i++) {
    result *= 10;
  }
  return result;
}

String _group(String whole, {required bool indian}) {
  if (whole.length <= 3) return whole;
  final tail = whole.substring(whole.length - 3);
  var head = whole.substring(0, whole.length - 3);
  final groups = <String>[];
  final size = indian ? 2 : 3;
  while (head.length > size) {
    groups.insert(0, head.substring(head.length - size));
    head = head.substring(0, head.length - size);
  }
  groups.insert(0, head);
  return '${groups.join(',')},$tail';
}

/// A random version-4 identifier, for idempotency keys (so a retried request never happens twice).
String newIdempotencyKey(int Function(int max) nextInt) {
  const hex = '0123456789abcdef';
  final chars = List<String>.generate(32, (_) => hex[nextInt(16)]);
  chars[12] = '4';
  chars[16] = hex[8 + nextInt(4)];
  final s = chars.join();
  return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
}
