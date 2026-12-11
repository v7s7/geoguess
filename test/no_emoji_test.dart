// The UI uses icons, not emoji.
//
// Emoji render as a different picture on every platform, ignore the app's
// colour scheme and can't be sized against the type scale, so the app looked
// assembled rather than designed. Everything visible now goes through
// AppIcons. This test is the guard — it fails if an emoji reappears in a
// widget or a localized string.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Pictographic ranges. Deliberately excludes the Arabic block, so the Arabic
/// translations do not trip it.
final _emoji = RegExp(
  '[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}'
  '\u{1F1E6}-\u{1F1FF}\u{FE0F}\u{2190}-\u{21FF}]',
  unicode: true,
);

/// The share grid is the one place emoji are the right call: it is plain text
/// the player pastes into a chat, where an icon font cannot follow. Changing
/// it would break sharing, not restyle it.
const _allowed = {'lib/services/daily_challenge_service.dart'};

/// Generated from the .arb files, so fixing it means fixing the source.
bool _generated(String path) => path.contains('app_localizations');

void main() {
  test('no emoji in widgets or localized strings', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File) continue;
      final path = entity.path;
      if (!path.endsWith('.dart') && !path.endsWith('.arb')) continue;
      if (_allowed.contains(path) || _generated(path)) continue;

      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        // Comments are not user-visible, so an arrow in a code comment is fine.
        final trimmed = line.trimLeft();
        if (trimmed.startsWith('//')) continue;
        if (_emoji.hasMatch(line)) {
          offenders.add('$path:${i + 1}  ${line.trim()}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'Use an AppIcons entry instead of an emoji:\n'
          '${offenders.join('\n')}',
    );
  });

  test('the share grid still uses emoji, because it is pasted as text', () {
    final src =
        File('lib/services/daily_challenge_service.dart').readAsStringSync();

    expect(
      _emoji.hasMatch(src),
      isTrue,
      reason: 'The shareable result grid must stay emoji — an icon font '
          'cannot survive a copy-paste into a chat app.',
    );
  });
}
