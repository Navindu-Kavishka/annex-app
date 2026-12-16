// shopping list item model
class ShoppingItem {
  // constructor with defaults
  const ShoppingItem({
    required this.id,
    required this.houseId,
    required this.name,
    this.quantity = '',
    this.note = '',
    this.addedBy = '',
    this.bought = false,
    this.boughtBy,
    this.version = 1,
    this.updatedAt,
    this.deleted = false,
  });

  // mark missing copyWith argument
  static const Object _keep = Object();

  // item fields
  final String id;
  final String houseId;
  final String name;
  final String quantity;
  final String note;
  final String addedBy;
  final bool bought;
  final String? boughtBy;
  final int version;
  final DateTime? updatedAt;
  final bool deleted;

  // table column names
  static const List<String> columns = <String>[
    'id',
    'house_id',
    'name',
    'quantity',
    'note',
    'added_by',
    'bought',
    'bought_by',
    'version',
    'updated_at',
    'deleted',
  ];

  // build item from api json
  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String,
      houseId: json['houseId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      quantity: json['quantity'] as String? ?? '',
      note: json['note'] as String? ?? '',
      addedBy: json['addedBy'] as String? ?? '',
      bought: json['bought'] as bool? ?? false,
      boughtBy: json['boughtBy'] as String?,
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
      deleted: json['deleted'] as bool? ?? false,
    );
  }

  // convert item to api json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'houseId': houseId,
        'name': name,
        'quantity': quantity,
        'note': note,
        'addedBy': addedBy,
        'bought': bought,
        'boughtBy': boughtBy,
        'version': version,
        'updatedAt': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted,
      };

  // build item from database row
  factory ShoppingItem.fromRow(Map<String, Object?> row) {
    return ShoppingItem(
      id: row['id'] as String,
      houseId: row['house_id'] as String? ?? '',
      name: row['name'] as String? ?? '',
      quantity: row['quantity'] as String? ?? '',
      note: row['note'] as String? ?? '',
      addedBy: row['added_by'] as String? ?? '',
      bought: (row['bought'] as int? ?? 0) == 1,
      boughtBy: row['bought_by'] as String?,
      version: row['version'] as int? ?? 1,
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? ''),
      deleted: (row['deleted'] as int? ?? 0) == 1,
    );
  }

  // convert item to database row
  Map<String, Object?> toRow() => <String, Object?>{
        'id': id,
        'house_id': houseId,
        'name': name,
        'quantity': quantity,
        'note': note,
        'added_by': addedBy,
        'bought': bought ? 1 : 0,
        'bought_by': boughtBy,
        'version': version,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
      };

  // copy item with changes
  ShoppingItem copyWith({
    String? name,
    String? quantity,
    String? note,
    bool? bought,
    Object? boughtBy = _keep,
    int? version,
    DateTime? updatedAt,
    bool? deleted,
  }) {
    return ShoppingItem(
      id: id,
      houseId: houseId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      note: note ?? this.note,
      addedBy: addedBy,
      bought: bought ?? this.bought,
      // keep or clear bought by
      boughtBy: identical(boughtBy, _keep) ? this.boughtBy : boughtBy as String?,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      deleted: deleted ?? this.deleted,
    );
  }
}
