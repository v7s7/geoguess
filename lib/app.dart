import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'pages/home_page.dart';
import 'services/auth_service.dart';
import 'services/mistakes_provider.dart';
import 'startup_logger.dart';
import 'theme/app_icons.dart';
import 'services/purchase_service.dart';

// --- LocaleProvider ---
class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  LocaleProvider() {
    _loadLocale();
  }

  void setLocale(Locale loc) async {
    _locale = loc;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', loc.languageCode);
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('language_code');
    if (code != null) {
      _locale = Locale(code);
      notifyListeners();
    }
  }
}

// --- Main App Widget ---
class GeoGuessApp extends StatelessWidget {
  const GeoGuessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MistakesProvider(),
      child: Consumer2<LocaleProvider, ThemeProvider>(
        builder: (context, localeProv, themeProv, child) {
          return MaterialApp(
            title: 'GeoGuess Flags',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.themeData(localeProv.locale),
            darkTheme: AppTheme.darkThemeData(localeProv.locale),
            themeMode: themeProv.themeMode,
            locale: localeProv.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en'),
              Locale('ar'),
            ],
            builder: _wideScreenShell,
            home: const _StartupGate(),
          );
        },
      ),
    );
  }
}

/// Keeps the phone layout phone-shaped on a desktop browser.
///
/// Every screen here is designed for a single narrow column. Run it in a 2000px
/// window and each card stretches into a letterbox: a "Start" button a metre
/// wide, list rows with the icon at one edge and nothing beside it, and text
/// lines far past a comfortable reading measure.
///
/// Below [_maxContentWidth] this is a no-op, so nothing changes on a phone.
/// Above it, the app is pinned to that width and centred on a plain backdrop.
///
/// MediaQuery is overridden rather than just clipping, so anything that asks
/// how wide the screen is gets the answer the layout actually has. Clipping
/// alone leaves widgets sizing themselves against a viewport they cannot use.
Widget _wideScreenShell(BuildContext context, Widget? child) {
  if (child == null) return const SizedBox.shrink();

  final media = MediaQuery.of(context);
  if (media.size.width <= _maxContentWidth) return child;

  final dark = Theme.of(context).brightness == Brightness.dark;

  return ColoredBox(
    // A quiet ground so the column reads as deliberate rather than as a page
    // that failed to fill the window.
    color: dark ? const Color(0xFF0B1220) : const Color(0xFFE8EDF3),
    child: Center(
      child: ClipRect(
        child: SizedBox(
          width: _maxContentWidth,
          child: MediaQuery(
            data: media.copyWith(
              size: Size(_maxContentWidth, media.size.height),
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Wide enough for the answer buttons to breathe, narrow enough to stay a
/// phone-shaped column rather than a stretched web page.
const double _maxContentWidth = 480;

class _StartupGate extends StatefulWidget {
  const _StartupGate();

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  bool _startupComplete = false;
  String _status = 'Preparing app…';
  String? _startupWarning;
  Timer? _watchdog;

  @override
  void initState() {
    super.initState();
    // Hard safety net: if bootstrap somehow hangs (e.g. a plugin on iOS never
    // returns), force the UI past the startup screen after 15s so the user
    // is never stuck on a black / spinning screen.
    _watchdog = Timer(const Duration(seconds: 15), () {
      if (!mounted || _startupComplete) return;
      startupLog('startup watchdog fired; forcing HomePage');
      _startupWarning ??=
          'Startup took too long. Continuing without online services.';
      setState(() => _startupComplete = true);
    });
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    startupLog('startup widget shown');

    await _initializeFirebase();
    if (!mounted) return;

    final auth = context.read<AuthService>();
    if (_startupWarning == null) {
      await auth.initialize();
    } else {
      auth.markUnavailable(_startupWarning);
    }
    if (!mounted) return;

    // An entitlement bought on another device, or before a reinstall, lands
    // here. Unawaited on purpose: startup must not block on a network read,
    // and the local cache already carries the answer for this device.
    if (auth.uid != null) {
      unawaited(context.read<PurchaseService>().syncPremiumFromAccount());
    }

    startupLog('navigating to home');
    _watchdog?.cancel();
    setState(() => _startupComplete = true);
  }

  Future<void> _initializeFirebase() async {
    setState(() => _status = 'Starting services…');
    startupLog('before Firebase init');
    try {
      if (kIsWeb) {
        // On iOS Safari/Chrome (both use WebKit), the Firebase JS interop
        // globals (`firebase.apps`, `firebase.initializeApp`) are resolved
        // lazily and may not be available on the very first Dart frame.
        // Yielding 200 ms lets the JS engine finish evaluating all bundled
        // modules before we touch the interop.  If the first attempt still
        // throws a "Null check operator" error, we retry once after a longer
        // pause — this covers slower devices and cold-start cache misses.
        await Future<void>.delayed(const Duration(milliseconds: 200));
        if (Firebase.apps.isEmpty) {
          try {
            await Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform,
            );
          } catch (firstError) {
            startupLog('Firebase init attempt 1 failed ($firstError); retrying…');
            await Future<void>.delayed(const Duration(milliseconds: 800));
            // Second attempt — if this also throws the outer catch handles it.
            await Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform,
            );
          }
        }
      } else {
        // On native we apply a 10 s safety cap.
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          ).timeout(const Duration(seconds: 10));
        }
      }
      startupLog('after Firebase init');
    } on TimeoutException {
      _startupWarning = 'Firebase startup timed out. Continuing without online services.';
      startupLog('Firebase init timed out; continuing without online services');
    } catch (e, stack) {
      // Store the real exception so the auth UI can display it on mobile
      // where console logs are not accessible (helps diagnose iOS-specific errors).
      _startupWarning = 'Firebase init failed: $e';
      startupLog('Firebase init failed: $e');
      debugPrintStack(stackTrace: stack, label: '[GeoGuess][startup]');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_startupComplete) {
      final l10n = AppLocalizations.of(context);
      return _StartupScreen(
        status: l10n == null ? 'Loading interface…' : _status,
      );
    }
    startupLog('_StartupGate build: showing HomePage');
    return const HomePage();
  }
}

class _StartupScreen extends StatelessWidget {
  final String status;

  const _StartupScreen({required this.status});

  @override
  Widget build(BuildContext context) {
    // NOTE: do NOT mark Scaffold const — status must render dynamically.
    return Scaffold(
      backgroundColor: const Color(0xFF4F46E5),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.flag, size: 56, color: Colors.white),
            const SizedBox(height: 20),
            const Text(
              'GeoGuess Flags',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              status,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}
