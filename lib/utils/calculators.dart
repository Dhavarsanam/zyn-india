import 'dart:math';

/// Monthly EMI for a reducing-balance loan.
int emi({
  required int principal,
  required double annualRate,
  required int months,
}) {
  if (principal <= 0 || months <= 0) return 0;
  final r = annualRate / 12 / 100;
  if (r == 0) return (principal / months).round();
  final f = pow(1 + r, months);
  return (principal * r * f / (f - 1)).round();
}
