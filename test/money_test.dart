import 'package:annex/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TC04: Rs 1,000 among three is 333.34, 333.33, 333.33', () {
    final List<int> shares = Money.splitEqually(100000, 3);

    expect(shares, <int>[33334, 33333, 33333]);
    // The important part is not the order, it is that nothing is lost:
    expect(shares.fold(0, (int total, int share) => total + share), 100000);
  });

  test('format writes rupees the way a receipt does', () {
    expect(Money.format(125050), 'Rs 1,250.50');
    expect(Money.format(0), 'Rs 0.00');
    expect(Money.format(-60000), '-Rs 600.00');
  });

  test('parse reads what people actually type', () {
    expect(Money.parse('3000'), 300000);
    expect(Money.parse('1,250.50'), 125050);
    expect(Money.parse('Rs 300'), 30000);
    expect(Money.parse(' 0.5 '), 50);
  });

  test('parse returns null when there is no number in the text', () {
    expect(Money.parse(''), isNull);
    expect(Money.parse('rent'), isNull);
  });

  test('splitting among nobody is empty, not a crash', () {
    expect(Money.splitEqually(100000, 0), isEmpty);
  });
}
