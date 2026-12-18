import 'package:annex/data/repositories/auth_repository.dart';
import 'package:annex/viewmodels/auth_view_model.dart';
import 'package:annex/views/screens/auth/register_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  testWidgets('TC01: a malformed email never reaches the API', (tester) async {
    final _MockAuthRepository repository = _MockAuthRepository();
    when(() => repository.currentUser).thenReturn(null);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthViewModel>.value(
        value: AuthViewModel(repository),
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Nimal Perera',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'nimal@');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret123',
    );

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    // The form stops the request: no round trip for a typo.
    expect(find.text('That email address looks wrong'), findsOneWidget);
    verifyNever(
      () => repository.signUp(
        name: any(named: 'name'),
        email: any(named: 'email'),
        password: any(named: 'password'),
        phone: any(named: 'phone'),
      ),
    );
  });
}
