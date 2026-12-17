import 'package:intl/intl.dart';

// format money from cents
class Money {
  // no instances needed
  const Money._();

  // cents in one rupee
  static const int centsPerRupee = 100;

  // format cents as rupees
  static String format(int cents) {
    // format cents as rupees
    final NumberFormat pattern = NumberFormat('#,##0.00');
    final String digits = pattern.format(cents.abs() / centsPerRupee);
    return '${cents < 0 ? '-' : ''}Rs $digits';
  }

  // parse typed amount into cents
  static int? parse(String text) {
    // strip non number characters
    final String cleaned = text.replaceAll(RegExp(r'[^0-9.]'), '');
    if (cleaned.isEmpty) return null;
    final double? rupees = double.tryParse(cleaned);
    if (rupees == null) return null;
    // convert rupees to cents
    return (rupees * centsPerRupee).round();
  }

  // split amount into equal shares
  static List<int> splitEqually(int amountCents, int people) {
    // no people, no shares
    if (people <= 0) return const <int>[];
    final int each = amountCents ~/ people;
    final int leftover = amountCents % people;
    // hand out leftover cents
    return List<int>.generate(
      people,
      (int index) => index < leftover ? each + 1 : each,
    );
  }
}
