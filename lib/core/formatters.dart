import 'package:intl/intl.dart';

final money = NumberFormat.currency(symbol: r'$', decimalDigits: 0);
final moneyCents = NumberFormat.currency(symbol: r'$', decimalDigits: 2);
final shortDate = DateFormat('MMM d');
final fullDate = DateFormat('EEE, MMM d · h:mm a');
final timeOnly = DateFormat('h:mm a');

String relativeTime(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds.abs() < 60) return 'now';
  if (diff.isNegative) {
    final d = diff.abs();
    if (d.inDays >= 1) return 'in ${d.inDays}d';
    if (d.inHours >= 1) return 'in ${d.inHours}h';
    return 'in ${d.inMinutes}m';
  }
  if (diff.inDays >= 7) return shortDate.format(dt);
  if (diff.inDays >= 1) return '${diff.inDays}d ago';
  if (diff.inHours >= 1) return '${diff.inHours}h ago';
  return '${diff.inMinutes}m ago';
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
