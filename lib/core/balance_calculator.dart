import '../models/expense.dart';
import '../models/member.dart';
import '../models/settlement.dart';

// suggested payment
class Transfer {
  const Transfer({
    required this.fromUserId,
    required this.toUserId,
    required this.amountCents,
  });

  // transfer fields
  final String fromUserId;
  final String toUserId;
  final int amountCents;
}

// balances screen data
class Balances {
  const Balances({required this.netCents, required this.transfers});

  // net balance per member
  final Map<String, int> netCents;
  final List<Transfer> transfers;

  // net balance of one member
  int netOf(String userId) => netCents[userId] ?? 0;

  // empty balances
  static const Balances empty = Balances(
    netCents: <String, int>{},
    transfers: <Transfer>[],
  );
}

// calculate balances
class BalanceCalculator {
  const BalanceCalculator._();

  // calculate house balances
  static Balances calculate({
    required List<Member> members,
    required List<Expense> expenses,
    required List<Settlement> settlements,
  }) {
    // start everyone at zero
    final Map<String, int> net = <String, int>{
      for (final Member member in members) member.userId: 0,
    };

    // skip members who left
    void addToNet(String userId, int cents) {
      final int? current = net[userId];
      if (current == null) return;
      net[userId] = current + cents;
    }

    // credit payer and debit shares
    for (final Expense expense in expenses) {
      addToNet(expense.paidBy, expense.amountCents);
      for (final ExpenseShare share in expense.shares) {
        addToNet(share.userId, -share.amountCents);
      }
    }

    // apply settlements to balances
    for (final Settlement settlement in settlements) {
      addToNet(settlement.fromUserId, settlement.amountCents);
      addToNet(settlement.toUserId, -settlement.amountCents);
    }

    // return nets and transfers
    return Balances(netCents: net, transfers: whoOwesWhom(net));
  }

  // match debtors with creditors
  static List<Transfer> whoOwesWhom(Map<String, int> net) {
    // debtors sorted by amount
    final List<MapEntry<String, int>> debtors = net.entries
        .where((MapEntry<String, int> entry) => entry.value < 0)
        .map((MapEntry<String, int> entry) =>
            MapEntry<String, int>(entry.key, -entry.value))
        .toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value.compareTo(a.value));
    // creditors sorted by amount
    final List<MapEntry<String, int>> creditors = net.entries
        .where((MapEntry<String, int> entry) => entry.value > 0)
        .toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value.compareTo(a.value));

    // match debtors with creditors
    final List<Transfer> transfers = <Transfer>[];
    int debtor = 0;
    int creditor = 0;
    while (debtor < debtors.length && creditor < creditors.length) {
      final int owed = debtors[debtor].value;
      final int due = creditors[creditor].value;
      final int amount = owed < due ? owed : due;
      // record a payment
      if (amount > 0) {
        transfers.add(Transfer(
          fromUserId: debtors[debtor].key,
          toUserId: creditors[creditor].key,
          amountCents: amount,
        ));
      }
      // reduce both remaining amounts
      debtors[debtor] = MapEntry<String, int>(debtors[debtor].key, owed - amount);
      creditors[creditor] = MapEntry<String, int>(creditors[creditor].key, due - amount);
      // move to next person
      if (debtors[debtor].value == 0) debtor += 1;
      if (creditors[creditor].value == 0) creditor += 1;
    }
    return transfers;
  }
}
