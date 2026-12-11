// Regression test for flag sizing.
//
// The bundled flags are all 320px wide but range from 320x126 (Qatar) to
// 320x390 (Nepal). FlagBox used to be a full-width box with the flag contained
// inside it, so the frame stayed put while the flag itself landed at a
// different size on every question. The frame now carries a fixed ratio, which
// is what these lock down.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/widgets/flag_box.dart';

/// The two extremes of the bundled set.
const _wide = 'assets/flags/qa.png'; // 320x126 — widest
const _tall = 'assets/flags/np.png'; // 320x390 — the only one taller than wide

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(
        // A column that would happily stretch a full-width child, so a
        // regression back to `width: double.infinity` shows up as a size change.
        body: Column(children: [child]),
      ),
    );

void main() {
  testWidgets('flags of opposite ratios get an identical frame', (tester) async {
    await tester.pumpWidget(_host(const FlagBox(asset: _wide, height: 190)));
    final wide = tester.getSize(find.byType(FlagBox));

    await tester.pumpWidget(_host(const FlagBox(asset: _tall, height: 190)));
    final tall = tester.getSize(find.byType(FlagBox));

    expect(wide, tall,
        reason: 'Qatar and Nepal should occupy the same footprint');
  });

  testWidgets('frame width follows the shared ratio, not the parent',
      (tester) async {
    await tester.pumpWidget(_host(const FlagBox(asset: _wide, height: 190)));

    expect(
      tester.getSize(find.byType(FlagBox)),
      const Size(190 * FlagBox.flagFrameRatio, 190),
      reason: 'the frame should be 3:2, not stretched to the column width',
    );
  });

  testWidgets('an explicit width still wins, for thumbnails', (tester) async {
    await tester.pumpWidget(
      _host(const FlagBox(asset: _wide, height: 40, width: 60)),
    );

    expect(tester.getSize(find.byType(FlagBox)), const Size(60, 40));
  });

  testWidgets('an unbounded height keeps the ratio inside its slot',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            height: 300,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: FlagBox(asset: _tall, height: double.infinity)),
              ],
            ),
          ),
        ),
      ),
    ));

    final frame = tester.getSize(find.byType(AspectRatio));
    expect(frame.width / frame.height, closeTo(FlagBox.flagFrameRatio, 0.01));
  });

  testWidgets('flags are contained, never cropped', (tester) async {
    await tester.pumpWidget(_host(const FlagBox(asset: _wide, height: 190)));

    // Cropping to fill would cut the detail that distinguishes one flag from
    // another, so BoxFit.contain here is load-bearing, not cosmetic.
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
  });
}
