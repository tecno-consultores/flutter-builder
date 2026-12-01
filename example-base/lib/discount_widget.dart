import 'package:flutter/widgets.dart';

int calculateDiscount(int amount, int percent) {
  if (amount < 0 || percent < 0 || percent > 100) {
    throw ArgumentError('Amount must be >= 0 and percent in [0, 100].');
  }
  return amount - (amount * percent) ~/ 100;
}

class DiscountBadge extends StatelessWidget {
  const DiscountBadge({
    required this.amount,
    required this.percent,
    super.key,
  });

  final int amount;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final finalPrice = calculateDiscount(amount, percent);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: Text('Total: $finalPrice')),
    );
  }
}
