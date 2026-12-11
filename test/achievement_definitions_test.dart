// Guards the achievement catalog: ids stay unique (a duplicate would make
// findById ambiguous and double-count the unlock total) and every entry has
// real localized text.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'package:geoguess_flags/models/achievement.dart';

Future<BuildContext> _localizedContext(WidgetTester tester, Locale locale) async {
  late BuildContext captured;
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(builder: (context) {
      captured = context;
      return const SizedBox.shrink();
    }),
  ));
  await tester.pump();
  return captured;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('achievement definitions', () {
    test('every achievement id is unique', () {
      final ids = Achievements.all.map((a) => a.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('findById resolves every achievement', () {
      for (final achievement in Achievements.all) {
        expect(Achievements.findById(achievement.id), same(achievement));
      }
      expect(Achievements.findById('no_such_id'), isNull);
    });

    testWidgets('every achievement resolves a real Arabic title and description',
        (tester) async {
      // An entry missing its switch case falls back to the English [title],
      // so the Arabic text differing from it proves the l10n key is wired.
      final context = await _localizedContext(tester, const Locale('ar'));
      for (final achievement in Achievements.all) {
        expect(achievement.localizedTitle(context), isNot(achievement.title),
            reason: '${achievement.id} title is not localized');
        expect(achievement.localizedDescription(context),
            isNot(achievement.description),
            reason: '${achievement.id} description is not localized');
      }
    });
  });
}
