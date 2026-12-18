import 'package:annex/core/balance_calculator.dart';
import 'package:annex/models/expense.dart';
import 'package:annex/models/member.dart';
import 'package:annex/models/settlement.dart';
import 'package:flutter_test/flutter_test.dart';

// test balance maths
Member memberOf(String userId) => Member(
      id: 'm-$userId',
      houseId: 'h1',
      userId: userId,
      displayName: 'Person $userId',
    );

// test bill helper
Expense billOf({
  required String paidBy,
  required int totalCents,
  required Map<String, int> shares,
}) {
  return Expense(
    id: 'bill-$paidBy-$totalCents',
    houseId: 'h1',
    title: 'A bill',
    amountCents: totalCents,
    paidBy: paidBy,
    date: DateTime.utc(2026, 12, 7),
    // one share per person
    shares: <ExpenseShare>[
      for (final MapEntry<String, int> share in shares.entries)
        ExpenseShare(userId: share.key, amountCents: share.value),
    ],
  );
}

// test payment helper
Settlement settlementOf({
  required String from,
  required String to,
  required int amountCents,
}) {
  return Settlement(
    id: 'settlement-$from-$to',
    houseId: 'h1',
    fromUserId: from,
    toUserId: to,
    amountCents: amountCents,
    date: DateTime.utc(2026, 12, 8),
  );
}

void main() {
  // three people two bills
  test('TC05: two bills between three people need exactly two payments', () {
    final Balances balances = BalanceCalculator.calculate(
      members: <Member>[memberOf('A'), memberOf('B'), memberOf('C')],
      expenses: <Expense>[
        // a pays rent split three ways
        billOf(paidBy: 'A', totalCents: 300000, shares: <String, int>{
          'A': 100000,
          'B': 100000,
          'C': 100000,
        }),
        // b pays gas split three ways
        billOf(paidBy: 'B', totalCents: 60000, shares: <String, int>{
          'A': 20000,
          'B': 20000,
          'C': 20000,
        }),
      ],
      settlements: const <Settlement>[],
    );

    // check net balances
    expect(balances.netOf('A'), 180000);
    expect(balances.netOf('B'), -60000);
    expect(balances.netOf('C'), -120000);

    // check suggested payments
    expect(balances.transfers, hasLength(2));
    expect(balances.transfers[0].fromUserId, 'C');
    expect(balances.transfers[0].toUserId, 'A');
    expect(balances.transfers[0].amountCents, 120000);
    expect(balances.transfers[1].fromUserId, 'B');
    expect(balances.transfers[1].toUserId, 'A');
    expect(balances.transfers[1].amountCents, 60000);
  });

  // earlier payment reduces debt
  test('a payment that already happened cancels part of the debt', () {
    final Balances balances = BalanceCalculator.calculate(
      members: <Member>[memberOf('A'), memberOf('B')],
      expenses: <Expense>[
        billOf(paidBy: 'A', totalCents: 300000, shares: <String, int>{
          'A': 150000,
          'B': 150000,
        }),
      ],
      settlements: <Settlement>[settlementOf(from: 'B', to: 'A', amountCents: 50000)],
    );

    // check remaining debt
    expect(balances.netOf('A'), 100000);
    expect(balances.netOf('B'), -100000);
    expect(balances.transfers.single.fromUserId, 'B');
    expect(balances.transfers.single.amountCents, 100000);
  });

  // former member ignored
  test('the shares of somebody who left do not invent a stranger', () {
    final Balances balances = BalanceCalculator.calculate(
      members: <Member>[memberOf('A')],
      expenses: <Expense>[
        billOf(paidBy: 'A', totalCents: 100000, shares: <String, int>{
          'A': 50000,
          'C': 50000, // c moved out
        }),
      ],
      settlements: const <Settlement>[],
    );

    // check no stranger balance
    expect(balances.netOf('C'), 0);
    expect(balances.netOf('A'), 50000);
    expect(balances.transfers, isEmpty);
  });

  // everybody square
  test('a house where everybody is square suggests no payments', () {
    final Balances balances = BalanceCalculator.calculate(
      members: <Member>[memberOf('A'), memberOf('B')],
      expenses: <Expense>[
        billOf(paidBy: 'A', totalCents: 100000, shares: <String, int>{
          'A': 50000,
          'B': 50000,
        }),
      ],
      settlements: <Settlement>[settlementOf(from: 'B', to: 'A', amountCents: 50000)],
    );

    // check zero balances
    expect(balances.netOf('A'), 0);
    expect(balances.netOf('B'), 0);
    expect(balances.transfers, isEmpty);
  });
}
