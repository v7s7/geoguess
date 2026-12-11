import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/achievement.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../theme/app_icons.dart';

class AchievementsPage extends StatefulWidget {
  const AchievementsPage({super.key});

  @override
  State<AchievementsPage> createState() => _AchievementsPageState();
}

class _AchievementsPageState extends State<AchievementsPage> {
  UserProfile? _profile;
  bool _loading = true;
  StreamSubscription<UserProfile?>? _profileSub;
  Set<String> _previousUnlocked = {};

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  void _startListening() {
    final uid = context.read<AuthService>().uid;
    if (uid == null) { setState(() => _loading = false); return; }
    _profileSub = UserService().watchProfile(uid).listen((p) {
      if (!mounted) return;
      // Detect newly unlocked achievements to show a banner
      if (p != null && _profile != null) {
        final newOnes = p.achievements
            .where((id) => !_previousUnlocked.contains(id))
            .toList();
        for (final id in newOnes) {
          final a = Achievements.findById(id);
          if (a != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Row(children: [
                Icon(a.icon, color: a.color, size: 20),
                const SizedBox(width: 10),
                Text(AppLocalizations.of(context)!.achievementUnlocked(a.localizedTitle(context)), style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFF1E1B4B),
              duration: const Duration(seconds: 3),
            ));
          }
        }
      }
      _previousUnlocked = Set<String>.from(p?.achievements ?? []);
      setState(() { _profile = p; _loading = false; });
    }, onError: (_) { if (mounted) setState(() => _loading = false); });
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _profile?.achievements ?? [];
    final total = Achievements.all.length;
    final count = unlocked.length;

    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)]),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 20),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(AppIcons.achievements, color: Colors.white, size: 22),
                              const SizedBox(width: 8),
                              Text(AppLocalizations.of(context)!.achievementsTitle, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('$count / $total', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Progress bar
          if (!_loading)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppLocalizations.of(context)!.progress, style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.inkSoftOf(context))),
                      Text('${(count / total * 100).toInt()}%', style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: count / total),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOut,
                    builder: (_, v, __) => ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(value: v, backgroundColor: AppColors.surfaceVariantOf(context), valueColor: const AlwaysStoppedAnimation(AppColors.secondary), minHeight: 8),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.9,
                    ),
                    itemCount: Achievements.all.length,
                    itemBuilder: (context, i) {
                      final a = Achievements.all[i];
                      final done = unlocked.contains(a.id);
                      return _AchievementCard(a: a, unlocked: done, delay: i * 60);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final Achievement a;
  final bool unlocked;
  final int delay;
  const _AchievementCard({required this.a, required this.unlocked, required this.delay});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showDetails(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: unlocked ? a.color.withOpacity(0.08) : AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: unlocked ? a.color.withOpacity(0.4) : AppColors.borderOf(context),
            width: unlocked ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (unlocked ? a.color : Colors.black).withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Badge
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 58, height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: unlocked ? a.color.withOpacity(0.15) : AppColors.surfaceVariantOf(context),
                    border: Border.all(
                      color: unlocked ? a.color.withOpacity(0.4) : AppColors.borderOf(context),
                      width: 2,
                    ),
                  ),
                ),
                Icon(
                  a.icon,
                  size: 28,
                  color: unlocked ? a.color : AppColors.inkSoftOf(context),
                ),
                if (!unlocked)
                  Positioned(
                    bottom: 0, right: 0,
                    child: Container(
                      width: 20, height: 20,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.borderOf(context), border: Border.all(color: AppColors.surfaceOf(context), width: 2)),
                      child: const Icon(Icons.lock_rounded, size: 11, color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              a.localizedTitle(context),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: unlocked ? AppColors.inkOf(context) : AppColors.inkSoftOf(context),
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (unlocked) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: a.color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(AppLocalizations.of(context)!.unlockedExclaim, style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay), duration: 350.ms).scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1));
  }

  void _showDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 50, height: 5, decoration: BoxDecoration(color: AppColors.borderOf(context), borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 24),
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(shape: BoxShape.circle, color: unlocked ? a.color.withOpacity(0.15) : AppColors.surfaceVariantOf(context)),
              child: Icon(a.icon, size: 36, color: unlocked ? a.color : AppColors.inkSoftOf(context)),
            ),
            const SizedBox(height: 16),
            Text(a.localizedTitle(context), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.inkOf(context))),
            const SizedBox(height: 8),
            Text(a.localizedDescription(context), style: TextStyle(fontSize: 15, color: AppColors.inkSoftOf(context)), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: unlocked ? AppColors.success.withOpacity(0.15) : AppColors.surfaceVariantOf(context),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    unlocked ? AppIcons.unlocked : AppIcons.locked,
                    size: 14,
                    color: unlocked ? AppColors.success : AppColors.inkSoftOf(context),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    unlocked ? AppLocalizations.of(context)!.unlockedLabel : AppLocalizations.of(context)!.lockedLabel,
                    style: TextStyle(
                      color: unlocked
                          ? AppColors.success
                          : AppColors.inkSoftOf(context),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
