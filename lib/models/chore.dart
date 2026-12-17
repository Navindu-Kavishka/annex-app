import 'dart:convert';

// rotating chore model
class Chore {
  // chore constructor
  const Chore({
    required this.id,
    required this.houseId,
    required this.title,
    this.frequency = 'weekly',
    this.rotation = const <String>[],
    this.currentIndex = 0,
    this.lastDoneBy,
    this.lastDoneAt,
    this.createdBy = '',
    this.version = 1,
    this.updatedAt,
    this.deleted = false,
  });

  // chore fields
  final String id;
  final String houseId;
  final String title;
  final String frequency; // 'daily' or 'weekly'
  final List<String> rotation;
  final int currentIndex;
  final String? lastDoneBy;
  final DateTime? lastDoneAt;
  final String createdBy;
  final int version;
  final DateTime? updatedAt;
  final bool deleted;

  // database column names
  static const List<String> columns = <String>[
    'id',
    'house_id',
    'title',
    'frequency',
    'rotation',
    'current_index',
    'last_done_by',
    'last_done_at',
    'created_by',
    'version',
    'updated_at',
    'deleted',
  ];

  // get current turn user id
  String? get currentUserId {
    if (rotation.isEmpty) return null;
    final int index = currentIndex % rotation.length;
    return rotation[index < 0 ? 0 : index];
  }

  // build chore from json
  factory Chore.fromJson(Map<String, dynamic> json) {
    return Chore(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      frequency: json['frequency'] as String? ?? 'weekly',
      rotation: parseRotation(json['rotation']),
      currentIndex: (json['currentIndex'] as num?)?.toInt() ?? 0,
      lastDoneBy: json['lastDoneBy'] as String?,
      lastDoneAt: DateTime.tryParse(json['lastDoneAt'] as String? ?? ''),
      createdBy: json['createdBy'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deleted: json['deleted'] as bool? ?? false,
    );
  }

  // chore to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'houseId': houseId,
        'title': title,
        'frequency': frequency,
        'rotation': rotation,
        'currentIndex': currentIndex,
        'lastDoneBy': lastDoneBy,
        'lastDoneAt': lastDoneAt?.toUtc().toIso8601String(),
        'createdBy': createdBy,
        'version': version,
        'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted,
      };

  // build chore from database row
  factory Chore.fromRow(Map<String, Object?> row) {
    return Chore(
      id: row['id'] as String,
      houseId: row['house_id'] as String? ?? '',
      title: row['title'] as String? ?? '',
      frequency: row['frequency'] as String? ?? 'weekly',
      rotation: parseRotation(row['rotation']),
      currentIndex: row['current_index'] as int? ?? 0,
      lastDoneBy: row['last_done_by'] as String?,
      lastDoneAt: DateTime.tryParse(row['last_done_at'] as String? ?? ''),
      createdBy: row['created_by'] as String? ?? '',
      version: row['version'] as int? ?? 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
      deleted: (row['deleted'] as int? ?? 0) == 1,
    );
  }

  // chore to database row
  Map<String, Object?> toRow() => <String, Object?>{
        'id': id,
        'house_id': houseId,
        'title': title,
        'frequency': frequency,
        'rotation': jsonEncode(rotation),
        'current_index': currentIndex,
        'last_done_by': lastDoneBy,
        'last_done_at': lastDoneAt?.toUtc().toIso8601String(),
        'created_by': createdBy,
        'version': version,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
      };

  // read rotation list
  static List<String> parseRotation(Object? raw) {
    if (raw is List) {
      return raw.whereType<String>().toList();
    }
    if (raw is! String || raw.isEmpty) return const <String>[];
    // decode rotation json text
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <String>[];
      return decoded.whereType<String>().toList();
    } on FormatException {
      return const <String>[];
    }
  }

  // copy chore with changes
  Chore copyWith({
    String? title,
    String? frequency,
    List<String>? rotation,
    int? currentIndex,
    String? lastDoneBy,
    DateTime? lastDoneAt,
    int? version,
    DateTime? updatedAt,
    bool? deleted,
  }) {
    return Chore(
      id: id,
      houseId: houseId,
      title: title ?? this.title,
      frequency: frequency ?? this.frequency,
      rotation: rotation ?? this.rotation,
      currentIndex: currentIndex ?? this.currentIndex,
      lastDoneBy: lastDoneBy ?? this.lastDoneBy,
      lastDoneAt: lastDoneAt ?? this.lastDoneAt,
      createdBy: createdBy,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }
}

// chore history row
class ChoreLog {
  // chore log constructor
  const ChoreLog({
    required this.id,
    required this.houseId,
    required this.choreId,
    required this.doneBy,
    required this.doneAt,
    this.version = 1,
    this.updatedAt,
    this.deleted = false,
  });

  // chore log fields
  final String id;
  final String houseId;
  final String choreId;
  final String doneBy;
  final DateTime doneAt;
  final int version;
  final DateTime? updatedAt;
  final bool deleted;

  // log column names
  static const List<String> columns = <String>[
    'id',
    'house_id',
    'chore_id',
    'done_by',
    'done_at',
    'version',
    'updated_at',
    'deleted',
  ];

  // build log from json
  factory ChoreLog.fromJson(Map<String, dynamic> json) {
    return ChoreLog(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      choreId: json['choreId'] as String? ?? '',
      doneBy: json['doneBy'] as String? ?? '',
      doneAt: DateTime.tryParse(json['doneAt'] as String? ?? '') ?? DateTime.now().toUtc(),
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deleted: json['deleted'] as bool? ?? false,
    );
  }

  // log to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'houseId': houseId,
        'choreId': choreId,
        'doneBy': doneBy,
        'doneAt': doneAt.toUtc().toIso8601String(),
        'version': version,
        'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted,
      };

  // build log from database row
  factory ChoreLog.fromRow(Map<String, Object?> row) {
    return ChoreLog(
      id: row['id'] as String,
      houseId: row['house_id'] as String? ?? '',
      choreId: row['chore_id'] as String? ?? '',
      doneBy: row['done_by'] as String? ?? '',
      doneAt: DateTime.tryParse(row['done_at'] as String? ?? '') ?? DateTime.now().toUtc(),
      version: row['version'] as int? ?? 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
      deleted: (row['deleted'] as int? ?? 0) == 1,
    );
  }

  // log to database row
  Map<String, Object?> toRow() => <String, Object?>{
        'id': id,
        'house_id': houseId,
        'chore_id': choreId,
        'done_by': doneBy,
        'done_at': doneAt.toUtc().toIso8601String(),
        'version': version,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
      };
}
