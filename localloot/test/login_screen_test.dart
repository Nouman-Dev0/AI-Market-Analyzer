import 'package:flutter_test/flutter_test.dart';
import 'package:localloot/providers/auth_provider.dart';
import 'package:localloot/screens/auth/login_screen.dart';
import 'package:localloot/services/auth_service.dart';
import 'package:localloot/services/service_registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeAuth implements AuthService {
  _FakeAuth(this.fails);
  final bool fails;

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (fails) throw Exception('Network connection failed.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final original = ServiceRegistry.auth;
  tearDown(() => ServiceRegistry.auth = original);

  for (final fails in [false, true]) {
    testWidgets('forgot password ${fails ? 'reports a failure' : 'confirms the email'}', (tester) async {
      ServiceRegistry.auth = _FakeAuth(fails);
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: LoginScreen()),
      ));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
      await tester.tap(find.text('Forgot Password?'));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Password reset email sent'), fails ? findsNothing : findsOneWidget);
      expect(find.text('Network connection failed.'), fails ? findsOneWidget : findsNothing);
    });
  }
}
