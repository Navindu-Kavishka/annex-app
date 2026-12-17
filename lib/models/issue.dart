// house issue for landlord
class Issue {
  // constructor with defaults
  const Issue({
    required this.id,
    required this.houseId,
    required this.title,
    this.description = '',
    this.priority = 'medium',
    this.status = 'open',
    this.reportedBy = '',
    this.version = 1,
    this.updatedAt,
    this.deleted = false,
  });

  // issue fields
  final String id;
  final String houseId;
  final String title;
  final String description;
  final String priority; // low | medium | high
  final String status; // open | in_progress | fixed
  final String reportedBy;
  final int version;
  final DateTime? updatedAt;
  final bool deleted;

  // allowed priorities and statuses
  static const List<String> priorities = <String>['low', 'medium', 'high'];
  static const List<String> statuses = <String>['open', 'in_progress', 'fixed'];

  // database column names
  static const List<String> columns = <String>[
    'id',
    'house_id',
    'title',
    'description',
    'priority',
    'status',
    'reported_by',
    'version',
    'updated_at',
    'deleted',
  ];

  // check if not fixed
  bool get isOpen => status != 'fixed';

  // build from server json
  factory Issue.fromJson(Map<String, dynamic> json) {
    return Issue(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      priority: json['priority'] as String? ?? 'medium',
      status: json['status'] as String? ?? 'open',
      reportedBy: json['reportedBy'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deleted: json['deleted'] as bool? ?? false,
    );
  }

  // convert to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'houseId': houseId,
        'title': title,
        'description': description,
        'priority': priority,
        'status': status,
        'reportedBy': reportedBy,
        'version': version,
        'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted,
      };

  // build from database row
  factory Issue.fromRow(Map<String, Object?> row) {
    return Issue(
      id: row['id'] as String,
      houseId: row['house_id'] as String? ?? '',
      title: row['title'] as String? ?? '',
      description: row['description'] as String? ?? '',
      priority: row['priority'] as String? ?? 'medium',
      status: row['status'] as String? ?? 'open',
      reportedBy: row['reported_by'] as String? ?? '',
      version: row['version'] as int? ?? 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
      deleted: (row['deleted'] as int? ?? 0) == 1,
    );
  }

  // convert to database row
  Map<String, Object?> toRow() => <String, Object?>{
        'id': id,
        'house_id': houseId,
        'title': title,
        'description': description,
        'priority': priority,
        'status': status,
        'reported_by': reportedBy,
        'version': version,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
      };

  // copy with changes
  Issue copyWith({
    String? title,
    String? description,
    String? priority,
    String? status,
    int? version,
    DateTime? updatedAt,
    bool? deleted,
  }) {
    return Issue(
      id: id,
      houseId: houseId,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      reportedBy: reportedBy,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }
}
