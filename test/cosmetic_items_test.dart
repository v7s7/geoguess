// The cosmetics catalog just grew past one screenful, so besides the id and
// l10n invariants this checks the shop grid actually scrolls to the last item
// instead of overflowing.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'package:geoguess_flags/models/cosmetic_item.dart';
import 'package:geoguess_flags/pages/shop_page.dart';
import 'package:geoguess_flags/services/auth_service.dart';
import 'package:geoguess_flags/services/daily_challenge_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cosmetic items', () {
    test('every cosmetic id is unique', () {
      final ids = CosmeticItem.all.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    testWidgets('every cosmetic resolves a real Arabic name', (tester) async {
      // An item missing its switch case falls back to the English [name], so
      // the Arabic text differing from it proves the l10n key is wired.
      late BuildContext captured;
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (context) {
          captured = context;
          return const SizedBox.shrink();
        }),
      ));
      await tester.pump();
      for (final item in CosmeticItem.all) {
        expect(item.localizedName(captured), isNot(item.name),
            reason: '${item.id} name is not localized');
      }
    });

    testWidgets('the shop grid scrolls through the whole catalog', (tester) async {
      await tester.pumpWidget(MultiProvider(
        providers: [
          // Signed out: renders the full catalog.
          ChangeNotifierProvider(create: (_) => AuthService()),
          // The power-ups section reads the freeze count from here.
          ChangeNotifierProvider(create: (_) => DailyChallengeService()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ShopPage(),
        ),
      ));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);

      final lastName = CosmeticItem.all.last.name;
      await tester.scrollUntilVisible(
        find.text(lastName),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(lastName), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Let the staggered card animations finish before teardown.
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
