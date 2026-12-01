import 'package:flutter_test/flutter_test.dart';
import 'package:qa11x_flutter_smoke/discount_widget.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('calculateDiscount', () {
    test('computes valid percentage discounts', () {
      expect(calculateDiscount(200, 15), 170);
      expect(calculateDiscount(0, 0), 0);
      expect(calculateDiscount(100, 100), 0);
    });

    test('rejects invalid inputs', () {
      expect(() => calculateDiscount(-1, 10), throwsArgumentError);
      expect(() => calculateDiscount(100, -1), throwsArgumentError);
      expect(() => calculateDiscount(100, 101), throwsArgumentError);
    });
  });

  testWidgets('DiscountBadge renders discounted total', (tester) async {
    await tester.pumpWidget(const DiscountBadge(amount: 200, percent: 15));
    expect(find.text('Total: 170'), findsOneWidget);
  });

  test('sqlite3 FFI opens in-memory database offline', () {
    final db = sqlite3.openInMemory();
    try {
      db.execute('CREATE TABLE items (id INTEGER PRIMARY KEY, price INTEGER);');
      db.execute('INSERT INTO items (price) VALUES (?);', <Object>[170]);
      final rows = db.select('SELECT price FROM items;');
      expect(rows.length, 1);
      expect(rows.first['price'], 170);
    } finally {
      db.close();
    }
  });
}
