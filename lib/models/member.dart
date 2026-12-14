/// One person's membership of one house: the join between a user and a house.
class Member {
  // member constructor
  const Member({
    required this.id,
    required this.houseId,
    required this.userId,
    required this.displayName,
    this.role = 'member',
    this.active = true,
    this.version = 1,
  });

  // member fields
  final String id;
  final String houseId;
  final String userId;
  final String displayName;
  final String role; // 'admin' or 'member'
  final bool active;
  final int version;

  // check admin role
  bool get isAdmin => role == 'admin';

  // build member from json
  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      role: json['role'] as String? ?? 'member',
      active: json['active'] as bool? ?? true,
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }

  // convert member to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'houseId': houseId,
        'userId': userId,
        'displayName': displayName,
        'role': role,
        'active': active,
        'version': version,
      };
}
