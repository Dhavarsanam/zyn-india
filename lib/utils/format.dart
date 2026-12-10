import '../l10n/tr.dart';
import '../models/car.dart';

/// Short month names, Jan … Dec.
const monthNames = _months;

const _months = [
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
  'Dec',
];

/// Groups digits the Indian way: 1234567 -> 12,34,567.
String groupIndian(int n) {
  final sign = n < 0 ? '-' : '';
  final s = n.abs().toString();
  if (s.length <= 3) return '$sign$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '$sign${parts.join(',')},$last3';
}

String formatPrice(int price) => '₹ ${groupIndian(price)}';

String formatKm(int km) => '${groupIndian(km)} km';

/// Compact price: 545000 -> ₹ 5.45 L, 31500000 -> ₹ 3.15 Cr.
String formatLakh(int price) {
  if (price >= 10000000) return '₹ ${_trim(price / 10000000)} Cr';
  if (price >= 100000) return '₹ ${_trim(price / 100000)} L';
  return formatPrice(price);
}

/// "₹ 5,45,000" for sale, "₹ 1,800 / day" for rentals. [short] uses lakhs.
String priceText(Car c, {bool short = false}) {
  final p = short ? formatLakh(c.price) : formatPrice(c.price);
  return c.isRent ? '$p ${tr(rentSuffix[c.rentPeriod] ?? '')}' : p;
}

/// Shown after a rental price.
const rentSuffix = {'day': '/ day', 'month': '/ month', 'year': '/ year'};

String _trim(double v) =>
    v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');

String timeAgo(DateTime d) {
  final now = DateTime.now();
  final diff = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff <= 0) return tr('TODAY');
  if (diff == 1) return tr('YESTERDAY');
  if (diff < 7) return tr('{n} DAYS AGO', {'n': diff});
  return '${_months[d.month - 1].toUpperCase()} ${d.day}';
}

String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String formatTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

String chatTime(DateTime d) {
  final label = timeAgo(d);
  if (label == tr('TODAY')) return formatTime(d);
  if (label == tr('YESTERDAY')) return tr('Yesterday');
  return '${d.day} ${_months[d.month - 1]}';
}

String formatMonthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';
