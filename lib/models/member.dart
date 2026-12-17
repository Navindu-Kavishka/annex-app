// house membership model
class Member {
  // constructor
  const Member({
    required this.id,
    required this.houseId,
    required this.userId,
    required this.displayName,
    this.role = 'member',
    this.active = true,
    this.joinedAt,
    this.version = 1,
    this.updatedAt,
    this.deleted = false,
  });

  // member fields
  final String id;
  final String houseId;
  final String userId;
  final String displayName;
  final String role; // 'admin' or 'member'
  final bool active;
  final DateTime? joinedAt;
  final int version;
  final DateTime? updatedAt;
  final bool deleted;

  // admin check
  bool get isAdmin => role == 'admin';

  // read-only members table
  static const List<String> columns = <String>[
    'id',
    'house_id',
    'user_id',
    'display_name',
    'role',
    'active',
    'joined_at',
    'version',
    'updated_at',
    'deleted',
  ];

  // build member from json
  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      role: json['role'] as String? ?? 'member',
      active: json['active'] as bool? ?? true,
      joinedAt: DateTime.tryParse(json['joinedAt'] as String? ?? ''),
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deleted: json['deleted'] as bool? ?? false,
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
        if (joinedAt != null) 'joinedAt': joinedAt!.toUtc().toIso8601String(),
        'version': version,
        'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted,
      };

  // build member from database row
  factory Member.fromRow(Map<String, Object?> row) {
    return Member(
      id: row['id'] as String,
      houseId: row['house_id'] as String? ?? '',
      userId: row['user_id'] as String? ?? '',
      displayName: row['display_name'] as String? ?? '',
      role: row['role'] as String? ?? 'member',
      active: (row['active'] as int? ?? 1) == 1,
      joinedAt: DateTime.tryParse(row['joined_at'] as String? ?? ''),
      version: row['version'] as int? ?? 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
      deleted: (row['deleted'] as int? ?? 0) == 1,
    );
  }

  // convert member to database row
  Map<String, Object?> toRow() => <String, Object?>{
        'id': id,
        'house_id': houseId,
        'user_id': userId,
        'display_name': displayName,
        'role': role,
        'active': active ? 1 : 0,
        'joined_at': (joinedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'version': version,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
      };
}
