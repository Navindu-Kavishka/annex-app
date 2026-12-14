// field validators
class Validators {
  const Validators._();

  // email pattern
  static final RegExp _email = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  // check name
  static String? name(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return 'Please enter your name';
    if (text.length < 2) return 'That name looks too short';
    return null;
  }

  // check email
  static String? email(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return 'Please enter your email';
    if (!_email.hasMatch(text)) return 'That email address looks wrong';
    return null;
  }

  // check password
  static String? password(String? value) {
    final String text = value ?? '';
    if (text.isEmpty) return 'Please choose a password';
    if (text.length < 6) return 'Use at least 6 characters';
    return null;
  }

  // check optional phone
  static String? phone(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return null; // optional phone
    if (text.length < 9) return 'That phone number looks too short';
    return null;
  }

  // check invite code
  static String? inviteCode(String? value) {
    final String text = (value ?? '').trim().toUpperCase();
    if (text.isEmpty) return 'Enter the code your housemate gave you';
    if (text.length != 6) return 'The code is 6 letters or digits';
    return null;
  }

  // check house name
  static String? houseName(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return 'Give the house a name';
    if (text.length > 40) return 'Keep it under 40 characters';
    return null;
  }

  // generic required field
  static String? required(String? value, [String label = 'This field']) {
    if ((value ?? '').trim().isEmpty) return '$label is required';
    return null;
  }
}
