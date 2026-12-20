import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khadamat/ui/onboarding/onboarding_screen.dart';

Widget _app(VoidCallback onFinish) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: OnboardingScreen(onFinish: onFinish),
);

void main() {
  testWidgets('shows two pages, then finishes', (tester) async {
    var finished = 0;
    await tester.pumpWidget(_app(() => finished++));
    await tester.pumpAndSettle();

    expect(find.text('كل اللي محتاجه في مكان واحد'), findsOneWidget);
    expect(find.text('التالي'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onb_next')));
    await tester.pumpAndSettle();

    expect(find.text('اتفق بنفسك وبأمان'), findsOneWidget);
    expect(find.text('ابدأ الآن'), findsOneWidget);
    expect(finished, 0);

    await tester.tap(find.byKey(const Key('onb_next')));
    await tester.pumpAndSettle();
    expect(finished, 1);
  });

  testWidgets('skip finishes immediately', (tester) async {
    var finished = 0;
    await tester.pumpWidget(_app(() => finished++));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onb_skip')));
    await tester.pumpAndSettle();
    expect(finished, 1);
  });
}