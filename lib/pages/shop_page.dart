import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/cosmetic_item.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/daily_challenge_service.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../theme/app_icons.dart';

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  static const int _freezePrice = 150;

  UserProfile? _profile;
  bool _loading = true;
  bool _buyingFreeze = false;
  bool _collectorChecked = false;
  StreamSubscription<UserProfile?>? _sub;

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  void _startListening() {
    final uid = context.read<AuthService>().uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    _sub = UserService().watchProfile(uid).listen(
      (p) {
        if (mounted) setState(() { _profile = p; _loading = false; });
        _maybeUnlockCollector(uid, p);
      },
      onError: (_) { if (mounted) setState(() => _loading = false); },
    );
  }

  /// Players who already owned 3 borders before the collector badge shipped
  /// have no reason to buy again — _handleBuy's check would never run for
  /// them, so the qualifying state is also awarded on sight here.
  Future<void> _maybeUnlockCollector(String uid, UserProfile? p) async {
    if (_collectorChecked || p == null) return;
    if (p.ownedCosmetics.length < 3 || p.achievements.contains('collector')) {
      return;
    }
    _collectorChecked = true;
    await UserService().unlockAchievement(uid, 'collector');
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _handleBuy(CosmeticItem item) async {
    final uid = context.read<AuthService>().uid;
    if (uid == null) return;

    final coins = _profile?.geoCoins ?? 0;
    if (coins < item.price) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!.notEnoughCoinsFor(item.price)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
      ));
      return;
    }

    final userSvc = UserService();
    final success = await userSvc.purchaseCosmetic(uid, item.id, item.price);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!.itemPurchased(item.localizedName(context))),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
      ));
      // Re-read rather than trusting the local stream copy: the purchase just
      // committed, and the badge must count what the server now holds.
      final profile = await userSvc.getProfile(uid);
      if ((profile?.ownedCosmetics.length ?? 0) >= 3) {
        await userSvc.unlockAchievement(uid, 'collector');
      }
    }
  }

  Future<void> _handleBuyFreeze() async {
    if (_buyingFreeze) return;
    final uid = context.read<AuthService>().uid;
    if (uid == null) return;
    final daily = context.read<DailyChallengeService>();
    if (daily.freezes >= DailyChallengeService.maxFreezes) return;

    final coins = _profile?.geoCoins ?? 0;
    if (coins < _freezePrice) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!.notEnoughCoinsFor(_freezePrice)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
      ));
      return;
    }

    setState(() => _buyingFreeze = true);
    // Spend first, grant second: a freeze is stored locally, so granting it
    // before the coins actually left the account would make it free offline.
    bool success = false;
    try {
      success = await UserService().spendCoins(uid, _freezePrice);
    } catch (_) {
      // Offline — the player keeps their coins and can retry.
    }
    // No mounted guard yet: `daily` is the app-lifetime service, and a spend
    // that committed must grant (or refund) even if the page was popped.
    if (success && !await daily.addFreeze()) {
      // At the cap despite the pre-check — a race got here first. Money back.
      try {
        await UserService().addCoins(uid, _freezePrice);
      } catch (_) {
        // Refund lost to the network; retrying blind risks double-crediting.
      }
      success = false;
    }
    if (!mounted) return;
    setState(() => _buyingFreeze = false);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!
            .itemPurchased(AppLocalizations.of(context)!.streakFreeze)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!.purchaseFailed),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
      ));
    }
  }

  Future<void> _handleEquip(CosmeticItem item) async {
    final uid = context.read<AuthService>().uid;
    if (uid == null) return;
    await UserService().equipCosmetic(uid, item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(AppLocalizations.of(context)!.itemEquipped(item.localizedName(context))),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primary,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final coins = _profile?.geoCoins ?? 0;
    final owned = _profile?.ownedCosmetics ?? [];
    final active = _profile?.activeAvatarBorder;
    final freezes = context.watch<DailyChallengeService>().freezes;

    return Scaffold(
      body: Column(
        children: [
          // ── Header ─────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF5B21B6), Color(0xFF7C3AED)],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(AppIcons.shop, color: Colors.white, size: 22),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  AppLocalizations.of(context)!.cosmeticShop,
                                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Coin balance
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(AppIcons.coins, size: 17, color: Colors.white),
                              const SizedBox(width: 5),
                              Text(
                                '$coins',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context)!.shopHint,
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Power-ups, then the cosmetics grid ─────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: _PowerUpsSection(
                            freezes: freezes,
                            canAfford: coins >= _freezePrice,
                            price: _freezePrice,
                            onBuy: _buyingFreeze ? null : _handleBuyFreeze,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        sliver: SliverGrid(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.82,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final item = CosmeticItem.all[i];
                              final isOwned = owned.contains(item.id);
                              final isEquipped = active == item.id;
                              return _ShopCard(
                                item: item,
                                isOwned: isOwned,
                                isEquipped: isEquipped,
                                canAfford: coins >= item.price,
                                onBuy: () => _handleBuy(item),
                                onEquip: () => _handleEquip(item),
                                delay: i * 60,
                              );
                            },
                            childCount: CosmeticItem.all.length,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _PowerUpsSection extends StatelessWidget {
  const _PowerUpsSection({
    required this.freezes,
    required this.canAfford,
    required this.price,
    required this.onBuy,
  });

  final int freezes;
  final bool canAfford;
  final int price;

  /// Null while a purchase is in flight, so a double-tap cannot pay twice.
  final VoidCallback? onBuy;

  static const _freezeColor = Color(0xFF0EA5E9);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final atCap = freezes >= DailyChallengeService.maxFreezes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.powerUps.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: AppColors.inkSoftOf(context),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderOf(context), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _freezeColor, width: 3),
                  color: _freezeColor.withValues(alpha: 0.08),
                ),
                child: const Icon(Icons.ac_unit_rounded,
                    size: 26, color: _freezeColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.streakFreeze,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.inkOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.streakFreezeDesc,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSoftOf(context),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.freezeOwnedCount(
                          freezes, DailyChallengeService.maxFreezes),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: atCap
                            ? _freezeColor
                            : AppColors.inkSoftOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 36,
                child: ElevatedButton.icon(
                  onPressed: (atCap || !canAfford) ? null : onBuy,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (atCap || !canAfford || onBuy == null)
                        ? AppColors.borderOf(context)
                        : _freezeColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(AppIcons.coins, size: 15),
                  label: Text(
                    '$price',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn(duration: 350.ms);
  }
}

class _ShopCard extends StatelessWidget {
  final CosmeticItem item;
  final bool isOwned;
  final bool isEquipped;
  final bool canAfford;
  final VoidCallback onBuy;
  final VoidCallback onEquip;
  final int delay;

  const _ShopCard({
    required this.item,
    required this.isOwned,
    required this.isEquipped,
    required this.canAfford,
    required this.onBuy,
    required this.onEquip,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isEquipped
              ? item.borderColor
              : isOwned
                  ? item.borderColor.withOpacity(0.4)
                  : AppColors.borderOf(context),
          width: isEquipped ? 2.5 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isEquipped ? item.borderColor : Colors.black).withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // Border preview ring + emoji
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: item.borderColor, width: 3),
                    color: item.borderColor.withOpacity(0.08),
                  ),
                ),
                Icon(item.icon, size: 30, color: item.borderColor),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.localizedName(context),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.inkOf(context),
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            // Status chip
            if (isEquipped)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: item.borderColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: item.borderColor.withOpacity(0.4)),
                ),
                child: Text(
                  AppLocalizations.of(context)!.equippedLabel,
                  style: TextStyle(
                    color: item.borderColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              )
            else if (isOwned)
              SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton(
                  onPressed: onEquip,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: item.borderColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                    padding: EdgeInsets.zero,
                  ),
                  child: Text(AppLocalizations.of(context)!.equip, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton.icon(
                  onPressed: canAfford ? onBuy : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canAfford ? const Color(0xFF7C3AED) : AppColors.borderOf(context),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(AppIcons.coins, size: 15),
                  label: Text(
                    '${item.price}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay), duration: 350.ms).scale(
      begin: const Offset(0.9, 0.9),
      end: const Offset(1.0, 1.0),
      delay: Duration(milliseconds: delay),
    );
  }
}
