import 'dart:convert';

// one person's bill share
class ExpenseShare {
  const ExpenseShare({required this.userId, required this.amountCents});

  // share fields
  final String userId;
  final int amountCents;

  // share from api json
  factory ExpenseShare.fromJson(Map<String, dynamic> json) {
    return ExpenseShare(
      userId: json['userId'] as String? ?? '',
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
    );
  }

  // share to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'userId': userId,
        'amountCents': amountCents,
      };

  // compare two shares
  @override
  bool operator ==(Object other) =>
      other is ExpenseShare &&
      other.userId == userId &&
      other.amountCents == amountCents;

  @override
  int get hashCode => Object.hash(userId, amountCents);
}

// shared house bill
class Expense {
  const Expense({
    required this.id,
    required this.houseId,
    required this.title,
    required this.amountCents,
    required this.paidBy,
    required this.date,
    this.category = 'other',
    this.splitType = 'equal',
    this.shares = const <ExpenseShare>[],
    this.note = '',
    this.createdBy = '',
    this.version = 1,
    this.updatedAt,
    this.deleted = false,
  });

  // expense fields
  final String id;
  final String houseId;
  final String title;
  final int amountCents;
  final String paidBy;
  final DateTime date;
  final String category;
  final String splitType; // 'equal' or 'custom'
  final List<ExpenseShare> shares;
  final String note;
  final String createdBy;
  final int version;
  final DateTime? updatedAt;
  final bool deleted;

  // allowed bill categories
  static const List<String> categories = <String>[
    'rent',
    'electricity',
    'water',
    'internet',
    'gas',
    'groceries',
    'other',
  ];

  // sqlite column names
  static const List<String> columns = <String>[
    'id',
    'house_id',
    'title',
    'category',
    'amount_cents',
    'paid_by',
    'date',
    'split_type',
    'shares',
    'note',
    'created_by',
    'version',
    'updated_at',
    'deleted',
  ];

  // total of all shares
  int get shareTotalCents =>
      shares.fold(0, (int total, ExpenseShare share) => total + share.amountCents);

  // validate bill shares
  bool get sharesAddUp => shareTotalCents == amountCents;

  // get month of bill
  String get monthKey {
    final String iso = date.toUtc().toIso8601String();
    return iso.substring(0, 7);
  }

  // expense from api json
  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      paidBy: json['paidBy'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now().toUtc(),
      category: json['category'] as String? ?? 'other',
      splitType: json['splitType'] as String? ?? 'equal',
      shares: parseShares(json['shares']),
      note: json['note'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deleted: json['deleted'] as bool? ?? false,
    );
  }

  // expense to api json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'houseId': houseId,
        'title': title,
        'category': category,
        'amountCents': amountCents,
        'paidBy': paidBy,
        'date': date.toUtc().toIso8601String(),
        'splitType': splitType,
        'shares': shares.map((ExpenseShare share) => share.toJson()).toList(),
        'note': note,
        'createdBy': createdBy,
        'version': version,
        'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted,
      };

  // expense from sqlite row
  factory Expense.fromRow(Map<String, Object?> row) {
    return Expense(
      id: row['id'] as String,
      houseId: row['house_id'] as String? ?? '',
      title: row['title'] as String? ?? '',
      category: row['category'] as String? ?? 'other',
      amountCents: row['amount_cents'] as int? ?? 0,
      paidBy: row['paid_by'] as String? ?? '',
      date: DateTime.tryParse(row['date'] as String? ?? '') ?? DateTime.now().toUtc(),
      splitType: row['split_type'] as String? ?? 'equal',
      shares: parseShares(row['shares']),
      note: row['note'] as String? ?? '',
      createdBy: row['created_by'] as String? ?? '',
      version: row['version'] as int? ?? 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
      deleted: (row['deleted'] as int? ?? 0) == 1,
    );
  }

  // expense to sqlite row
  Map<String, Object?> toRow() => <String, Object?>{
        'id': id,
        'house_id': houseId,
        'title': title,
        'category': category,
        'amount_cents': amountCents,
        'paid_by': paidBy,
        'date': date.toUtc().toIso8601String(),
        'split_type': splitType,
        'shares': encodeShares(shares),
        'note': note,
        'created_by': createdBy,
        'version': version,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
      };

  // parse shares json safely
  static List<ExpenseShare> parseShares(Object? raw) {
    if (raw is List) {
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> share) =>
              ExpenseShare.fromJson(Map<String, dynamic>.from(share)))
          .toList();
    }
    if (raw is! String || raw.isEmpty) return const <ExpenseShare>[];
    // decode shares json text
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <ExpenseShare>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> share) =>
              ExpenseShare.fromJson(Map<String, dynamic>.from(share)))
          .toList();
    } on FormatException {
      return const <ExpenseShare>[];
    }
  }

  // shares to json text
  static String encodeShares(List<ExpenseShare> shares) =>
      jsonEncode(shares.map((ExpenseShare share) => share.toJson()).toList());

  // copy with changed fields
  Expense copyWith({
    String? title,
    String? category,
    int? amountCents,
    String? paidBy,
    DateTime? date,
    String? splitType,
    List<ExpenseShare>? shares,
    String? note,
    int? version,
    DateTime? updatedAt,
    bool? deleted,
  }) {
    return Expense(
      id: id,
      houseId: houseId,
      title: title ?? this.title,
      category: category ?? this.category,
      amountCents: amountCents ?? this.amountCents,
      paidBy: paidBy ?? this.paidBy,
      date: date ?? this.date,
      splitType: splitType ?? this.splitType,
      shares: shares ?? this.shares,
      note: note ?? this.note,
      createdBy: createdBy,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }
}
