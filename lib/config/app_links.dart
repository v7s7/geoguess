/// External pages the app links out to.
///
/// Apple requires a reachable privacy policy for any app that creates accounts,
/// both as App Store Connect metadata and as something the player can actually
/// open. These are served from the project's own Firebase Hosting site: the
/// source lives in `web/privacy.html` and `web/terms.html`, which
/// `flutter build web` copies into `build/web/` — the directory
/// firebase.json publishes. So they survive a rebuild instead of being wiped
/// like anything dropped straight into the build output.
///
/// Publish them with:
///   flutter build web && firebase deploy --only hosting
///
/// A row is hidden when its URL is blank, so pointing at a page that does not
/// exist yet is never possible.
class AppLinks {
  const AppLinks._();

  static const String _site = 'https://geo-guess-2001.web.app';

  static const String privacyPolicy = '$_site/privacy.html';
  static const String termsOfService = '$_site/terms.html';

  /// Shown in the App Store listing and on both pages.
  static const String supportEmail = 'support@swd.bh';

  static bool get hasPrivacyPolicy => _isPublishable(privacyPolicy);
  static bool get hasTermsOfService => _isPublishable(termsOfService);

  /// Guards against shipping a link that cannot work: blank, or plain http,
  /// which iOS blocks under App Transport Security anyway.
  static bool _isPublishable(String url) =>
      url.isNotEmpty && url.startsWith('https://');
}
