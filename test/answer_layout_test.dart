// Regression test for the answer grid.
//
// Five or more choices are laid out two per row. The first version of that
// used a bare `CrossAxisAlignment.stretch` Row, which asks for infinite height
// inside the scrollable column it lives in and tripped a BoxConstraints
// assertion — but only at 5+ choices, so a hand test at the default 4 never
// saw it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'package:geoguess_flags/models/country.dart';
import 'package:geoguess_flags/models/game_config.dart';
import 'package:geoguess_flags/pages/game_page.dart';
import 'package:geoguess_flags/services/auth_service.dart';
import 'package:geoguess_flags/services/daily_challenge_service.dart';
import 'package:geoguess_flags/services/mistakes_provider.dart';

List<Country> _countries(int n) => List.generate(
      n,
      (i) => Country(
        // Deliberately long: half-width tiles are where a long name would clip.
        nameEn: 'Saint Vincent and the Grenadines $i',
        nameAr: 'سانت فنسنت وجزر غرينادين $i',
        cca2: 'C$i',
        region: 'Europe',
        capital: 'Capital $i',
      ),
    );

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MistakesProvider()),
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => DailyChallengeService()),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

Future<void> _pumpGame(WidgetTester tester, int choices, {Locale? locale}) async {
  await tester.pumpWidget(_app(
    GamePage(
      countries: _countries(40),
      config: GameConfig(
        mode: GameMode.quiz,
        questionCount: 5,
        choicesCount: choices,
      ),
    ),
    locale: locale ?? const Locale('en'),
  ));
  await tester.pump();
}

/// Replaces the page so its timers are disposed before the test ends.
Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final choices in [2, 4, 5, 6, 8]) {
    testWidgets('$choices choices lay out without an overflow', (tester) async {
      await _pumpGame(tester, choices);

      expect(tester.takeException(), isNull,
          reason: '$choices choices should lay out cleanly');

      await _teardown(tester);
    });
  }

  testWidgets('5+ choices pair up, 4 or fewer stay full width', (tester) async {
    await _pumpGame(tester, 4);
    expect(find.byType(IntrinsicHeight), findsNothing,
        reason: 'four choices should stay in a single column');
    await _teardown(tester);

    await _pumpGame(tester, 6);
    expect(find.byType(IntrinsicHeight), findsWidgets,
        reason: 'six choices should be laid out in paired rows');
    await _teardown(tester);
  });

  testWidgets('long names in Arabic still lay out at 6 choices', (tester) async {
    await _pumpGame(tester, 6, locale: const Locale('ar'));
    expect(tester.takeException(), isNull);
    await _teardown(tester);
  });
}
