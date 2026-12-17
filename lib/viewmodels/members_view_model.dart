import 'package:flutter/foundation.dart';

import '../data/repositories/member_repository.dart';
import '../models/member.dart';
import 'house_view_model.dart';

// house members and name lookup
class MembersViewModel extends ChangeNotifier {
  // constructor with repository and houses
  MembersViewModel({
    required MemberRepository repository,
    required HouseViewModel houses,
  })  : _repository = repository,
        _houses = houses;

  // dependencies
  final MemberRepository _repository;
  final HouseViewModel _houses;

  // members list and loading state
  List<Member> _members = const <Member>[];
  bool _loading = false;

  // getters
  List<Member> get members => _members;
  bool get loading => _loading;

  // load members of the house
  Future<void> load() async {
    final String? houseId = _houses.selectedHouseId;
    // no house selected
    if (houseId == null) {
      _members = const <Member>[];
      notifyListeners();
      return;
    }
    _loading = _members.isEmpty;
    notifyListeners();
    // fetch members from repository
    _members = await _repository.membersForHouse(houseId);
    _loading = false;
    notifyListeners();
  }

  // find member by user id
  Member? byUserId(String userId) {
    for (final Member member in _members) {
      if (member.userId == userId) return member;
    }
    return null;
  }

  // get display name
  String nameOf(String userId) {
    final Member? member = byUserId(userId);
    if (member == null) return 'Someone';
    return member.displayName.isEmpty ? 'Someone' : member.displayName;
  }

  // get first name
  String shortNameOf(String userId) {
    final String name = nameOf(userId);
    final List<String> parts = name.split(' ');
    return parts.isEmpty ? name : parts.first;
  }

  // short names for ids
  List<String> namesOf(List<String> userIds) =>
      userIds.map(shortNameOf).toList();

  // get avatar initial
  String initialsOf(String userId) {
    final String name = nameOf(userId);
    if (name.isEmpty || name == 'Someone') return '?';
    return name.substring(0, 1).toUpperCase();
  }
}