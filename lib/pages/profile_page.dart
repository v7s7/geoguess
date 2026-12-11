import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/cosmetic_item.dart';
import '../models/elo_tier.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/haptics_service.dart';
import '../services/user_service.dart';
import '../services/daily_challenge_service.dart';
import '../theme/app_theme.dart';
import 'shop_page.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../theme/app_icons.dart';
import '../config/app_links.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  UserProfile? _profile;
  bool _loading = true;
  bool _haptic = true;
  StreamSubscription<UserProfile?>? _profileSub;

  @override
  void initState() {
    super.initState();
    _haptic = HapticsService().enabled;
    _startListening();
  }

  void _startListening() {
    final uid = context.read<AuthService>().uid;
    if (uid == null) { setState(() => _loading = false); return; }
    _profileSub = UserService().watchProfile(uid).listen(
      (p) { if (mounted) setState(() { _profile = p; _loading = false; }); },
      onError: (_) { if (mounted) setState(() => _loading = false); },
    );
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }

  Widget _buildAvatarWithBorder(UserProfile? profile) {
    final borderId = profile?.activeAvatarBorder;
    Color? borderColor;
    if (borderId != null) {
      try {
        borderColor = CosmeticItem.all.firstWhere((c) => c.id == borderId).borderColor;
      } catch (_) {}
    }

    final avatar = CircleAvatar(
      radius: 40,
      backgroundColor: Colors.white.withOpacity(0.2),
      child: Text(
        profile?.username.isNotEmpty == true ? profile!.username[0].toUpperCase() : '?',
        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    );

    if (borderColor == null) return avatar;

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 4),
        boxShadow: [BoxShadow(color: borderColor.withOpacity(0.5), blurRadius: 12, spreadRadius: 2)],
      ),
      child: avatar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            decoration: const BoxDecoration(gradient: AppColors.gradientPrimary),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 28),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Text(AppLocalizations.of(context)!.profile, style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Avatar + name
                    _buildAvatarWithBorder(_profile)
                        .animate().scale(duration: 500.ms, curve: Curves.elasticOut),
                    const SizedBox(height: 10),
                    Text(
                      _profile?.username ?? auth.displayName ?? 'Player',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      auth.currentUser?.email ?? '',
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    // GeoCoins balance
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(AppIcons.coins, size: 15, color: Colors.white),
                          const SizedBox(width: 5),
                          Text(
                            '${_profile?.geoCoins ?? 0} coins',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // ELO Tier badge
                    if (_profile != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${EloTier.getLabel(_profile!.eloRating)} · ${_profile!.eloRating} ELO',
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Stats
                        Row(
                          children: [
                            _StatBox(AppLocalizations.of(context)!.statGames, '${_profile?.gamesPlayed ?? 0}', Icons.sports_esports_rounded, AppColors.primary),
                            const SizedBox(width: 10),
                            _StatBox(AppLocalizations.of(context)!.statWins, '${_profile?.gamesWon ?? 0}', Icons.emoji_events_rounded, Colors.amber),
                            const SizedBox(width: 10),
                            _StatBox(
                              AppLocalizations.of(context)!.dayStreak,
                              // Daily Challenge streak — the only streak the
                              // app keeps now.
                              '${context.watch<DailyChallengeService>().streak}',
                              Icons.local_fire_department_rounded,
                              AppColors.streak,
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _StatBox(AppLocalizations.of(context)!.statScore, '${_profile?.totalScore ?? 0}', Icons.star_rounded, AppColors.secondary),
                            const SizedBox(width: 10),
                            _StatBox(AppLocalizations.of(context)!.speedHighScore, '${_profile?.speedHighScore ?? 0}', Icons.bolt, AppColors.error),
                            const SizedBox(width: 10),
                            _StatBox(AppLocalizations.of(context)!.statBadges, '${_profile?.achievements.length ?? 0}', Icons.military_tech_rounded, AppColors.success),
                          ],
                        ),

                        const SizedBox(height: 24),

                        _SectionTitle(AppLocalizations.of(context)!.settingsTitle),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                          ),
                          child: Column(
                            children: [
                              SwitchListTile(
                                value: _haptic,
                                onChanged: (v) {
                                  setState(() => _haptic = v);
                                  HapticsService().enabled = v;
                                },
                                title: Text(AppLocalizations.of(context)!.hapticFeedback, style: TextStyle(fontWeight: FontWeight.w600)),
                                secondary: Container(
                                  width: 36, height: 36,
                                  decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                                  child: const Icon(Icons.vibration_rounded, color: AppColors.secondary, size: 20),
                                ),
                                activeColor: AppColors.primary,
                              ),
                              Divider(height: 1, indent: 16, color: AppColors.borderOf(context)),
                              // Dark mode toggle
                              Consumer<ThemeProvider>(
                                builder: (ctx, themeProv, _) => SwitchListTile(
                                  value: themeProv.isDark,
                                  onChanged: (v) => themeProv.setDark(v),
                                  title: Text(AppLocalizations.of(context)!.darkMode, style: TextStyle(fontWeight: FontWeight.w600)),
                                  secondary: Container(
                                    width: 36, height: 36,
                                    decoration: BoxDecoration(
                                      color: Colors.indigo.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.dark_mode_rounded, color: Colors.indigo, size: 20),
                                  ),
                                  activeColor: AppColors.primary,
                                ),
                              ),
                              if (AppLinks.hasPrivacyPolicy) ...[
                                Divider(height: 1, indent: 16, color: AppColors.borderOf(context)),
                                _LinkTile(
                                  icon: Icons.shield_outlined,
                                  tint: AppColors.secondary,
                                  label: AppLocalizations.of(context)!.privacyPolicy,
                                  url: AppLinks.privacyPolicy,
                                ),
                              ],
                              if (AppLinks.hasTermsOfService) ...[
                                Divider(height: 1, indent: 16, color: AppColors.borderOf(context)),
                                _LinkTile(
                                  icon: Icons.description_outlined,
                                  tint: AppColors.secondary,
                                  label: AppLocalizations.of(context)!.termsOfService,
                                  url: AppLinks.termsOfService,
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Shop button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopPage())),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF7C3AED),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            icon: const Icon(AppIcons.shop, size: 20),
                            label: Text(AppLocalizations.of(context)!.shop, style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),


                        const SizedBox(height: 12),

                        // Sign out
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await context.read<AuthService>().signOut();
                              if (mounted) Navigator.of(context).pop();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.logout_rounded),
                            label: Text(AppLocalizations.of(context)!.signOut, style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Deliberately the last thing on the page, quiet rather
                        // than a red button competing with Sign Out — the two
                        // are one tap apart and only one of them is reversible.
                        Center(
                          child: TextButton(
                            onPressed: _confirmDeleteAccount,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.inkSoftOf(context),
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.deleteAccount,
                              style: const TextStyle(
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.read<AuthService>();

    final result = await showDialog<_DeleteResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(
        onConfirm: (password) =>
            auth.deleteAccount(password: password, l10n: l10n),
      ),
    );

    if (!mounted) return;
    // Null covers a system back gesture, which is a cancel like any other.
    switch (result) {
      case null:
      case _DeleteResult(deleted: false, error: null):
        return;
      case _DeleteResult(deleted: false, error: final message?):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: AppColors.error),
        );
      case _DeleteResult(deleted: true):
        // The account is gone. The auth listener swaps the app back to the
        // sign-in screen, so this page only has to get out of the way.
        Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }
}

/// Outcome of the delete dialog. Three states that a nullable String would
/// have collapsed into two, with "cancelled" and "succeeded" both reading as
/// null — which would have silently signed people out for pressing back.
class _DeleteResult {
  final bool deleted;
  final String? error;

  const _DeleteResult.deleted()
      : deleted = true,
        error = null;
  const _DeleteResult.failed(String this.error) : deleted = false;
  const _DeleteResult.cancelled()
      : deleted = false,
        error = null;
}

/// Opens a URL in the system browser, reporting failure rather than doing
/// nothing — a settings row that silently ignores taps reads as a broken app.
class _LinkTile extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String label;
  final String url;
  const _LinkTile({
    required this.icon,
    required this.tint,
    required this.label,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        final failed = AppLocalizations.of(context)!.couldNotOpenLink;
        final opened = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        ).catchError((_) => false);
        if (!opened) {
          messenger.showSnackBar(SnackBar(content: Text(failed)));
        }
      },
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tint.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: tint, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Icon(Icons.open_in_new_rounded,
          size: 18, color: AppColors.inkSoftOf(context)),
    );
  }
}

/// Confirmation for account deletion.
///
/// Requires the password rather than a "yes" tap for two reasons: Firebase
/// rejects `delete()` on a sign-in older than a few minutes, and it stops a
/// borrowed unlocked phone from wiping someone's account in two taps.
///
/// Pops with null on success, or a message on failure. Cancelling pops with a
/// sentinel the caller treats as "nothing happened".
class _DeleteAccountDialog extends StatefulWidget {
  final Future<String?> Function(String password) onConfirm;
  const _DeleteAccountDialog({required this.onConfirm});

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _working = false;

  @override
  void initState() {
    super.initState();
    // Keeps the confirm button in step with the field; without this it stays
    // greyed out no matter what is typed, because nothing rebuilds.
    _controller.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _working = true);
    final error = await widget.onConfirm(_controller.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _working = false);
      Navigator.pop(context, _DeleteResult.failed(error));
      return;
    }
    Navigator.pop(context, const _DeleteResult.deleted());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      // A back gesture mid-delete would leave the purge running with no way to
      // report what happened. Before that, backing out is free.
      canPop: !_working,
      child: AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.deleteAccountWarning),
              const SizedBox(height: 16),
              Text(
                l10n.deleteAccountPasswordPrompt,
                style: TextStyle(
                    color: AppColors.inkSoftOf(context), fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                obscureText: true,
                enabled: !_working,
                autofocus: true,
                onSubmitted: (_) =>
                    _controller.text.isEmpty || _working ? null : _submit(),
                decoration: InputDecoration(
                  labelText: l10n.password,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_working) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(l10n.deleteAccountDeleting,
                          style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _working
                ? null
                : () => Navigator.pop(context, const _DeleteResult.cancelled()),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: _working || _controller.text.isEmpty ? null : _submit,
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(l10n.deleteAccountConfirm),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
  );
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatBox(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: TextStyle(fontSize: 10, color: AppColors.inkSoftOf(context)), textAlign: TextAlign.center),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
    );
  }
}
