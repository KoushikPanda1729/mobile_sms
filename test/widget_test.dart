import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skm_app/main.dart';

void main() {
  testWidgets('shows login screen with both roles', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Parent'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
  });

  // Signing in now calls the real backend (see lib/screens/login_screen.dart),
  // so a full sign-in flow needs a live server and isn't exercised as a widget
  // test here — the manual verification in lib/data/school_repository.dart's
  // field mappings was checked directly against the running backend instead.
}
