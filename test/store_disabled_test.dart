// The app ships free: no purchase is reachable and no product exists in App
// Store Connect.
//
// These lock the two halves together. A reachable paywall with the store off
// shows a button that can never complete a sale; a store switched on with no
// product configured queries a product id that has never existed, at launch,
// on the code path that has historically broken this app's startup.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/services/purchase_service.dart';

void main() {
  test('the store stays off while nothing is for sale', () {
    expect(
      PurchaseService.storeEnabled,
      isFalse,
      reason: 'Turning this on requires a product in App Store Connect and a '
          'way to reach the paywall. Both, in the same change.',
    );
  });

  test('no screen links to the paywall while the store is off', () {
    if (PurchaseService.storeEnabled) return; // wired up on purpose

    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      // The paywall may of course refer to itself.
      if (entity.path.endsWith('paywall_page.dart')) continue;
      if (entity.readAsStringSync().contains('PaywallPage')) {
        offenders.add(entity.path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'These link to the paywall while the store is disabled, so the '
          'button would lead to a screen that cannot sell anything:\n'
          '${offenders.join('\n')}',
    );
  });
}
