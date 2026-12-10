/// Phone numbers typed into an ad's title or description. Only subscribers
/// may see sellers' numbers, so ad text must not carry one.
///
/// Matches Indian mobiles with an optional +91 / 91 / 0 and single spaces,
/// dashes or dots between digits ("98400 12345", "+91-98400-12345",
/// "9.8.4.0.0.1.2.3.4.5"), and landlines ("044-2345 6789"). Prices
/// ("₹ 14,50,000"), years, km and registrations don't match. The admin panel
/// uses the same pattern (admin/src/utils/format.js).
final _phone = RegExp(
  r'(?<!\d)(?:(?:\+|00)?91[\s.-]?|0)?[6-9](?:[\s.-]?\d){9}(?!\d)'
  r'|(?<!\d)0\d{2,4}[\s-]\d{3,4}[\s-]?\d{3,4}(?!\d)',
);

/// The phone numbers in [text], as typed.
List<String> findPhones(String text) => [
  for (final m in _phone.allMatches(text)) m[0]!,
];

bool hasPhone(String text) => _phone.hasMatch(text);
