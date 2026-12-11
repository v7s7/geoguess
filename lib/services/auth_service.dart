import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../startup_logger.dart';
import 'user_service.dart';

class AuthService extends ChangeNotifier {
  FirebaseAuth? _auth;
  StreamSubscription<User?>? _authSubscription;
  bool _isInitialized = false;
  String? _startupError;

  User? get currentUser {
    try { return _auth?.currentUser; } catch (_) { return null; }
  }
  bool get isSignedIn => currentUser != null;
  bool get isInitialized => _isInitialized;
  bool get isAvailable => _auth != null;
  String? get uid => currentUser?.uid;
  String? get displayName => currentUser?.displayName;
  String? get startupError => _startupError;

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream.empty();

  AuthService();

  Future<void> initialize() async {
    if (_isInitialized) return;

    startupLog('before auth/session restore');
    try {
      _auth = FirebaseAuth.instance;

      // iOS Safari (and iOS Chrome, which also uses WebKit) restricts
      // IndexedDB in Private Browsing — quota is 0 and writes throw
      // QuotaExceededError.  Firebase Auth defaults to LOCAL persistence
      // (IndexedDB), so we gracefully fall back: LOCAL → SESSION → NONE.
      if (kIsWeb) {
        try {
          await _auth!.setPersistence(Persistence.LOCAL);
        } catch (_) {
          try {
            await _auth!.setPersistence(Persistence.SESSION);
            startupLog('auth: LOCAL persistence unavailable, using SESSION');
          } catch (_) {
            // In-memory only — user won't stay logged in across page loads,
            // but auth calls will still work (e.g. iOS Private Browsing).
            startupLog('auth: SESSION persistence unavailable, using NONE');
          }
        }
      }

      _authSubscription = _auth!.authStateChanges().listen((user) {
        notifyListeners();
        if (user != null) {
          // Same repair on cold start: a broken account otherwise stays broken
          // forever, since nothing else ever creates the profile document.
          unawaited(UserService().ensureProfile(
            uid: user.uid,
            fallbackUsername: user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : 'player${user.uid.substring(0, 6)}',
          ));
        }
      });
      _startupError = null;
      startupLog('after auth/session restore');
    } catch (e, stack) {
      _auth = null;
      _startupError = e.toString();
      startupLog('auth/session restore failed: $e');
      debugPrintStack(stackTrace: stack, label: '[GeoGuess][startup]');
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  void markUnavailable([String? reason]) {
    if (_isInitialized) return;
    _startupError = reason;
    _isInitialized = true;
    startupLog('auth/session restore skipped: ${reason ?? 'Firebase unavailable'}');
    notifyListeners();
  }

  /// Takes [l10n] so the message it returns is already in the player's
  /// language — these strings are shown verbatim in the sign-in UI, and they
  /// were the last place in the app still answering in English only.
  Future<String?> signUp({
    required String email,
    required String password,
    required String username,
    required AppLocalizations l10n,
  }) async {
    if (_auth == null) {
      // Surface the real startup failure so it is visible on mobile where
      // the browser console is not accessible.
      return l10n.errAuthUnavailable;
    }
    try {
      // Cheap pre-check so an obviously taken name is rejected before an
      // account exists. The authoritative claim happens in createProfile.
      final available = await UserService().isUsernameAvailable(username.trim());
      if (!available) {
        return l10n.errUsernameTakenPickAnother;
      }

      final cred = await _auth!.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      // Auth succeeded — update display name + Firestore profile.
      // Profile creation errors must NOT fail the sign-up (user already exists in Auth).
      try {
        await cred.user?.updateDisplayName(username.trim());
        await UserService().createProfile(
          uid: cred.user!.uid,
          username: username.trim(),
        );
      } on UsernameTakenException {
        // Someone claimed the name in the gap. The account is real and signed
        // in, so say what happened rather than pretending sign-up failed.
        notifyListeners();
        return l10n.errUsernameJustTaken;
      } catch (_) {
        // Profile creation failed (e.g. Firestore permission). Auth account was
        // still created — return success so the user is not stuck in a loop where
        // every retry says "email already in use".
      }
      notifyListeners();
      return null; // null = success
    } on FirebaseAuthException catch (e) {
      return _authError(l10n, e.code);
    } catch (e) {
      startupLog('signUp failed: $e');
      return l10n.errAuthGeneric;
    }
  }

  Future<String?> signIn({
    required String email,
    required String password,
    required AppLocalizations l10n,
  }) async {
    if (_auth == null) {
      return l10n.errAuthUnavailable;
    }
    try {
      final cred = await _auth!.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      // Heals an account whose profile write failed during sign-up — without
      // this, every stat that account ever earns is silently discarded.
      final uid = cred.user?.uid;
      if (uid != null) {
        await UserService().ensureProfile(
          uid: uid,
          fallbackUsername: cred.user?.displayName?.trim().isNotEmpty == true
              ? cred.user!.displayName!.trim()
              : 'player${uid.substring(0, 6)}',
        );
      }
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(l10n, e.code);
    } catch (e) {
      startupLog('signIn failed: $e');
      return l10n.errAuthGeneric;
    }
  }

  Future<void> signOut() async {
    try { await _auth?.signOut(); } catch (_) {}
    notifyListeners();
  }

  /// Permanently deletes the signed-in account and everything attached to it.
  ///
  /// Required by App Store guideline 5.1.1(v): an app that creates accounts has
  /// to be able to destroy them from inside the app.
  ///
  /// Returns null on success, or a message to show the player.
  ///
  /// The order is the whole trick. Firestore rules authorise every one of these
  /// deletes against `request.auth.uid`, so the moment the Auth user is gone the
  /// player loses permission to delete their own leftovers — the profile, the
  /// leaderboard row and, worst of all, the username claim, which would keep a
  /// name reserved for an account that no longer exists. So the documents go
  /// first, while credentials are still live, and the Auth user goes last.
  ///
  /// Firebase also refuses to delete an account whose sign-in is more than a few
  /// minutes old, which is why the password is re-entered rather than assumed.
  Future<String?> deleteAccount({
    required String password,
    required AppLocalizations l10n,
  }) async {
    final auth = _auth;
    final user = auth?.currentUser;
    if (auth == null || user == null) return l10n.errAuthUnavailable;

    final email = user.email;
    if (email == null || email.isEmpty) return l10n.errAuthGeneric;

    try {
      // Proves the person holding the phone is the account owner, and refreshes
      // the token so `delete()` below is not rejected as a stale login.
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } on FirebaseAuthException catch (e) {
      return _authError(l10n, e.code);
    } catch (e) {
      startupLog('reauthenticate failed: $e');
      return l10n.errAuthGeneric;
    }

    try {
      await UserService().purgeAccountData(user.uid);
    } catch (e) {
      // Refusing to continue is the safe call: deleting the Auth user now would
      // strand the documents forever, with nobody left who is allowed to remove
      // them and a username nobody can ever claim again.
      startupLog('account data purge failed: $e');
      return l10n.errDeleteAccountFailed;
    }

    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      return _authError(l10n, e.code);
    } catch (e) {
      startupLog('auth delete failed: $e');
      return l10n.errAuthGeneric;
    }

    notifyListeners();
    return null;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  String _authError(AppLocalizations l10n, String code) {
    switch (code) {
      case 'email-already-in-use':
        return l10n.errEmailInUse;
      case 'invalid-email':
        return l10n.errInvalidEmail;
      case 'weak-password':
        return l10n.errWeakPassword;
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return l10n.errWrongCredentials;
      case 'too-many-requests':
        return l10n.errTooManyRequests;
      case 'network-request-failed':
        return l10n.errNetwork;
      default:
        // The raw code goes to the log, not to the player — it meant nothing
        // to them and was never translated.
        startupLog('auth error code: $code');
        return l10n.errAuthGeneric;
    }
  }
}
