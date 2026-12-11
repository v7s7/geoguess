// The quest pool grows over time; these guard the invariants the rotation
// and the l10n wiring rely on.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'package:geoguess_flags/models/daily_quest.dart';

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

  group('quest definitions', () {
    test('every quest id is unique', () {
      final ids = QuestDefinitions.all.map((q) => q.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('getForToday returns 3 distinct quests from the pool', () {
      final today = QuestDefinitions.getForToday();
      expect(today, hasLength(3));
      expect(today.map((q) => q.id).toSet().length, 3);
      for (final quest in today) {
        expect(QuestDefinitions.all, contains(quest));
      }
    });

    testWidgets('every quest resolves a real Arabic title and description',
        (tester) async {
      // A quest missing its switch case falls back to the English [title], so
      // the Arabic text differing from it proves the l10n key is wired.
      final context = await _localizedContext(tester, const Locale('ar'));
      for (final quest in QuestDefinitions.all) {
        expect(quest.localizedTitle(context), isNot(quest.title),
            reason: '${quest.id} title is not localized');
        expect(quest.localizedDescription(context), isNot(quest.description),
            reason: '${quest.id} description is not localized');
      }
    });

    testWidgets('every quest resolves a non-empty English title and description',
        (tester) async {
      final context = await _localizedContext(tester, const Locale('en'));
      for (final quest in QuestDefinitions.all) {
        expect(quest.localizedTitle(context), isNotEmpty);
        expect(quest.localizedDescription(context), isNotEmpty);
      }
    });
  });
}
