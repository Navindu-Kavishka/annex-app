/// The signed-in person. Comes from /auth/login, /auth/register and /auth/me.
class AppUser {
  // constructor
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
  });

  // user fields
  final String id;
  final String name;
  final String email;
  final String? phone;

  // build user from json
  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
    );
  }

  // convert user to json
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'email': email,
        if (phone != null) 'phone': phone,
      };
}
