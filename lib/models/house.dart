/// A boarding house. Every other record belongs to one of these.
class House {
  // constructor with defaults
  const House({
    required this.id,
    required this.name,
    this.address = '',
    this.inviteCode = '',
    this.landlordName = '',
    this.landlordPhone = '',
    this.version = 1,
    this.updatedAt,
  });

  // house fields
  final String id;
  final String name;
  final String address;
  final String inviteCode;
  final String landlordName;
  final String landlordPhone;
  final int version;
  final DateTime? updatedAt;

  // build house from json
  factory House.fromJson(Map<String, dynamic> json) {
    final String? updated = json['updatedAt'] as String?;
    return House(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'My house',
      address: json['address'] as String? ?? '',
      inviteCode: json['inviteCode'] as String? ?? '',
      landlordName: json['landlordName'] as String? ?? '',
      landlordPhone: json['landlordPhone'] as String? ?? '',
      version: (json['version'] as num?)?.toInt() ?? 1,
      updatedAt: updated == null ? null : DateTime.tryParse(updated),
    );
  }

  // convert house to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'address': address,
        'inviteCode': inviteCode,
        'landlordName': landlordName,
        'landlordPhone': landlordPhone,
        'version': version,
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };
}
