// settlement record
class Settlement {
  // constructor
  const Settlement({
    required this.id,
    required this.houseId,
    required this.fromUserId,
    required this.toUserId,
    required this.amountCents,
    required this.date,
    this.note = '',
    this.createdBy = '',
    this.version = 1,
    this.updatedAt,
    this.deleted = false,
  });

  // settlement fields
  final String id;
  final String houseId;
  final String fromUserId;
  final String toUserId;
  final int amountCents;
  final DateTime date;
  final String note;
  final String createdBy;
  final int version;
  final DateTime? updatedAt;
  final bool deleted;

  // database column names
  static const List<String> columns = <String>[
    'id',
    'house_id',
    'from_user_id',
    'to_user_id',
    'amount_cents',
    'date',
    'note',
    'created_by',
    'version',
    'updated_at',
    'deleted',
  ];

  // build from server json
  factory Settlement.fromJson(Map<String, dynamic> json) {
    return Settlement(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      fromUserId: json['fromUserId'] as String? ?? '',
      toUserId: json['toUserId'] as String? ?? '',
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now().toUtc(),
      note: json['note'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deleted: json['deleted'] as bool? ?? false,
    );
  }

  // convert to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'houseId': houseId,
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'amountCents': amountCents,
        'date': date.toUtc().toIso8601String(),
        'note': note,
        'createdBy': createdBy,
        'version': version,
        'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted,
      };

  // build from database row
  factory Settlement.fromRow(Map<String, Object?> row) {
    return Settlement(
      id: row['id'] as String,
      houseId: row['house_id'] as String? ?? '',
      fromUserId: row['from_user_id'] as String? ?? '',
      toUserId: row['to_user_id'] as String? ?? '',
      amountCents: row['amount_cents'] as int? ?? 0,
      date: DateTime.tryParse(row['date'] as String? ?? '') ?? DateTime.now().toUtc(),
      note: row['note'] as String? ?? '',
      createdBy: row['created_by'] as String? ?? '',
      version: row['version'] as int? ?? 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
      // int to bool deleted flag
      deleted: (row['deleted'] as int? ?? 0) == 1,
    );
  }

  // convert to database row
  Map<String, Object?> toRow() => <String, Object?>{
        'id': id,
        'house_id': houseId,
        'from_user_id': fromUserId,
        'to_user_id': toUserId,
        'amount_cents': amountCents,
        'date': date.toUtc().toIso8601String(),
        'note': note,
        'created_by': createdBy,
        'version': version,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
      };
}
