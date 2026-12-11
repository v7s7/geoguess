import 'dart:async';
import 'package:flutter/foundation.dart'; // kIsWeb
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../startup_logger.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'analytics_service.dart';
import 'user_service.dart';

class PurchaseService extends ChangeNotifier {
  /// Whether the store is wired up at all.
  ///
  /// False while the app ships free. The paywall is unreachable and no product
  /// exists in App Store Connect, so every StoreKit call at launch is work that
  /// can only fail — `queryProductDetails` would look up a product id that has
  /// never been created. This app's worst bugs have been launch failures, so
  /// the cheapest fix is not to make the call.
  ///
  /// Flip to true in the same change that makes a purchase reachable again, and
  /// create the product in App Store Connect first — the two have to land
  /// together or the button appears with nothing behind it.
  static const bool storeEnabled = false;

  static const String premiumProductId = 'all_flags_pack';
  static const String _premiumKey = 'is_premium';

  // Lazy getter — InAppPurchase.instance is NEVER touched on Web,
  // which prevents the LateInitializationError thrown by the plugin.
  InAppPurchase get _iap => InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _isPremium = false;
  bool _isLoading = false;
  bool _isAvailable = false;
  ProductDetails? _product;
  String? _errorMessage;
  bool _purchaseSuccess = false;

  bool get isPremium => _isPremium;
  bool get isLoading => _isLoading;
  bool get isAvailable => _isAvailable;
  ProductDetails? get product => _product;
  String? get errorMessage => _errorMessage;
  bool get purchaseSuccess => _purchaseSuccess;

  String get priceString => _product?.price ?? '\$1.99';

  PurchaseService() {
    _initialize();
  }

  Future<void> _initialize() async {
    startupLog('purchase service init started');
    try {
      final prefs = await SharedPreferences.getInstance();
      _isPremium = prefs.getBool(_premiumKey) ?? false;
      notifyListeners();

      // Anyone who already owns the unlock keeps it — that is read above, from
      // storage and from their account. Only the store itself is skipped.
      if (!storeEnabled) {
        startupLog('purchase service idle: store disabled');
        return;
      }

      // IAP plugin does not support Web — skip entirely to avoid
      // LateInitializationError from the platform channel setup.
      // iOS / Android follow the full flow below.
      if (kIsWeb) {
        startupLog('purchase service init skipped on web');
        return;
      }

      _isAvailable = await _iap.isAvailable();
      if (!_isAvailable) {
        notifyListeners();
        startupLog('purchase service unavailable on this device');
        return;
      }

      _subscription = _iap.purchaseStream.listen(
        _onPurchaseUpdate,
        onError: (error) {
          _errorMessage = error.toString();
          _isLoading = false;
          notifyListeners();
          startupLog('purchase stream error: $error');
        },
      );

      await _loadProduct();
      startupLog('purchase service init finished');
    } catch (e, stack) {
      _errorMessage = 'Store services are temporarily unavailable.';
      startupLog('purchase service init failed: $e');
      debugPrintStack(stackTrace: stack, label: '[GeoGuess][startup]');
      notifyListeners();
    }
  }

  Future<void> _loadProduct() async {
    try {
      final response = await _iap.queryProductDetails({premiumProductId});
      if (response.productDetails.isNotEmpty) {
        _product = response.productDetails.first;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> buyPremium() async {
    if (!storeEnabled || _isPremium) return;
    _purchaseSuccess = false;
    _errorMessage = null;

    // Web: no real store — grant premium so the UI stays functional.
    if (kIsWeb) {
      await _setPremium(true);
      _purchaseSuccess = true;
      notifyListeners();
      return;
    }

    // Store unavailable or product not loaded yet.
    // On a real device / TestFlight this only fires if App Store Connect
    // does not have the product configured — fix: create the in-app purchase
    // product "all_flags_pack" in App Store Connect and set it to "Ready to Submit".
    if (!_isAvailable || _product == null) {
      _errorMessage = _isAvailable
          ? 'Product not found. Please contact support.'
          : 'In-App Purchases are not available on this device.';
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    final purchaseParam = PurchaseParam(productDetails: _product!);
    await _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> restorePurchases() async {
    if (!storeEnabled) return;
    if (kIsWeb) return; // no-op on Web
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();
    await _iap.restorePurchases();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearPurchaseSuccess() {
    _purchaseSuccess = false;
    notifyListeners();
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID == premiumProductId) {
        if (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored) {
          final wasPremium = _isPremium;
          await _setPremium(true);
          _purchaseSuccess = true;
          // A restore is not a sale, so only a first-time unlock is recorded.
          if (!wasPremium && purchase.status == PurchaseStatus.purchased) {
            unawaited(AnalyticsService()
                .purchaseCompleted(productId: premiumProductId));
          }
        } else if (purchase.status == PurchaseStatus.error) {
          _errorMessage = purchase.error?.message ?? 'Purchase failed';
          _purchaseSuccess = false;
        }

        if (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored) {
          await _iap.completePurchase(purchase);
        }
      }
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _setPremium(bool value) async {
    _isPremium = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumKey, value);
    notifyListeners();

    // Local storage is the offline cache; the account is the record. Without
    // this write the purchase is stranded on one device and a reinstall looks
    // like it never happened.
    if (value) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        try {
          await UserService().markPremium(uid);
        } catch (_) {
          // The player keeps their unlock either way — the local flag is
          // already set. Restore Purchases will retry the write later.
        }
      }
    }
  }

  /// Re-reads the entitlement from the signed-in account.
  ///
  /// Call after sign-in. This is what makes a purchase made on another device,
  /// or before a reinstall, apply without the player having to find Restore
  /// Purchases and guess that it is the thing they need.
  Future<void> syncPremiumFromAccount() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final owned = await UserService().fetchPremium(uid);
    // Null means we could not tell. Only a definite true upgrades the device;
    // a definite false never revokes, because the account may simply not have
    // caught up with a purchase this device just made.
    if (owned != true || _isPremium) return;

    _isPremium = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_premiumKey, true);
    } catch (_) {}
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
