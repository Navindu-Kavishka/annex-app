import '../../models/member.dart';
import '../local/member_dao.dart';

// load members of the house
class MemberRepository {
  // constructor with member dao
  MemberRepository({required MemberDao dao}) : _dao = dao;

  final MemberDao _dao;

  // load members of the house
  Future<List<Member>> membersForHouse(String houseId) => _dao.membersForHouse(houseId);
}
