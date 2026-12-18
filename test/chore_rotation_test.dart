import 'package:annex/models/chore.dart';
import 'package:flutter_test/flutter_test.dart';

// build a test chore
Chore choreWith(List<String> rotation, int index) => Chore(
      id: 'c1',
      houseId: 'h1',
      title: 'Kitchen',
      rotation: rotation,
      currentIndex: index,
    );

void main() {
  // turn moves through rotation
  test('TC11: the turn goes A, then B, then C, then A again', () {
    const List<String> rotation = <String>['A', 'B', 'C'];
    expect(choreWith(rotation, 0).currentUserId, 'A');
    expect(choreWith(rotation, 1).currentUserId, 'B');
    expect(choreWith(rotation, 2).currentUserId, 'C');
    // wrap rotation index
    expect(choreWith(rotation, 3).currentUserId, 'A');
    expect(choreWith(rotation, 5).currentUserId, 'C');
  });

  // single person rotation
  test('one person in the rotation keeps the turn forever', () {
    expect(choreWith(<String>['A'], 0).currentUserId, 'A');
    expect(choreWith(<String>['A'], 7).currentUserId, 'A');
  });

  // empty rotation
  test('a chore with nobody in the rotation has no turn', () {
    expect(choreWith(const <String>[], 0).currentUserId, isNull);
  });

  // rotation survives sqlite and json
  test('a rotation survives the trip through SQLite and JSON', () {
    final Chore chore = choreWith(<String>['A', 'B', 'C'], 2);
    expect(Chore.fromRow(chore.toRow()).currentUserId, 'C');
    // parse rotation list
    expect(Chore.fromJson(chore.toJson()).rotation, <String>['A', 'B', 'C']);
    expect(Chore.fromRow(chore.toRow()).rotation, <String>['A', 'B', 'C']);
  });
}
