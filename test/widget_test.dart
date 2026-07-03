import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/main.dart';
import 'package:app/features/onboarding/screens/intro_screens.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // No onboarding_seen flag and no access_token → _StartupScreen takes
    // its no-network branch (straight to the intro flow), so this doesn't
    // need a real backend.
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const FitBiteApp());

    // _StartupScreen holds open a real Timer no matter which branch
    // _checkSession takes (its own 1s splash floor), and this branch then
    // lands on intro's SplashScreen, which has its own 3s auto-advance
    // timer to OnboardingScreen1. Elapse past both so nothing is still
    // pending when the test tears the widget tree down — otherwise
    // flutter_test's "A Timer is still pending" invariant check fails.
    //
    // This has to be several smaller pumps, not one big
    // `pump(Duration(seconds: 5))`: the Navigator push triggered by the 3s
    // timer needs its own follow-up frames to actually mount the new
    // route, which a single post-elapse frame doesn't produce.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(find.byType(OnboardingScreen1), findsOneWidget);
  });
}
