/// Small pure functions that turn statements into what the Home screen shows. No widgets, so they are easy to test.
library;

import '../api/bank_api.dart';

/// "Good morning" ... "Good night", by the hour.
String greeting(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Good morning';
  if (h >= 12 && h < 17) return 'Good afternoon';
  if (h >= 17 && h < 22) return 'Good evening';
  return 'Good night';
}

/// "asha.rao@example.com" -> "Asha". Falls back to "there".
String firstName(String? email) {
  if (email == null || email.isEmpty) return 'there';
  final local = email.split('@').first;
  final word = local
      .split(RegExp(r'[._\-+0-9]'))
      .firstWhere((p) => p.isNotEmpty, orElse: () => '');
  if (word.isEmpty) return 'there';
  return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
}

/// The balance line: balance after each recent transaction, oldest first, ending at today's balance.
/// [newestFirst] is a statement as the server sends it.
List<double> balanceSeries(Account account, List<Txn> newestFirst,
    {int points = 24}) {
  final recent = newestFirst
      .take(points)
      .toList()
      .reversed
      .map((t) => t.balanceAfterMinor.toDouble())
      .toList();
  final today = account.balanceMinor.toDouble();
  if (recent.isEmpty) return [today, today];
  if (recent.last != today) recent.add(today);
  return recent;
}

/// Money in and out for each of the last [days] days (the last entry is today), in whole currency units.
class Flow {
  Flow(this.incoming, this.outgoing, this.labels, this.incomingMinor,
      this.outgoingMinor);

  final List<double> incoming;
  final List<double> outgoing;
  final List<String> labels;

  /// Totals over the whole period, in minor units.
  final int incomingMinor;
  final int outgoingMinor;
}

Flow weeklyFlow(List<Txn> txns, DateTime now, {int days = 7, int digits = 2}) {
  final today = DateTime(now.year, now.month, now.day);
  final scale = _pow10(digits).toDouble();
  final incoming = List<double>.filled(days, 0);
  final outgoing = List<double>.filled(days, 0);
  var inMinor = 0;
  var outMinor = 0;
  for (final t in txns) {
    final day = DateTime(t.createdAt.year, t.createdAt.month, t.createdAt.day);
    final ago = today.difference(day).inDays;
    if (ago < 0 || ago >= days) continue;
    final slot = days - 1 - ago;
    if (t.isCredit) {
      incoming[slot] += t.amountMinor / scale;
      inMinor += t.amountMinor;
    } else {
      outgoing[slot] += t.amountMinor / scale;
      outMinor += t.amountMinor;
    }
  }
  const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  final labels = [
    for (var i = 0; i < days; i++)
      names[today.subtract(Duration(days: days - 1 - i)).weekday - 1]
  ];
  return Flow(incoming, outgoing, labels, inMinor, outMinor);
}

/// "just now", "5 min ago", "3 h ago", "Yesterday", or "12 Nov".
String relativeTime(DateTime when, DateTime now) {
  final diff = now.difference(when);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(when.year, when.month, when.day);
  final daysAgo = today.difference(day).inDays;
  if (daysAgo == 0) return '${diff.inHours} h ago';
  if (daysAgo == 1) return 'Yesterday';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${when.day} ${months[when.month - 1]}';
}

int _pow10(int n) {
  var r = 1;
  for (var i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}
