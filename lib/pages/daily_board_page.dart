import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../game/daily_challenge.dart';
import '../services/auth_service.dart';
import '../services/daily_challenge_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chunky_button.dart';

/// Today's Daily Challenge board.
///
/// The service could already publish a score and compute a rank, but there was
/// nowhere to see any of it — the number was written and thrown away. This is
/// that screen, plus the share text, which is how a daily puzzle actually
/// travels.
class DailyBoardPage extends StatefulWidget {
  const DailyBoardPage({super.key});

  @override
  State<DailyBoardPage> createState() => _DailyBoardPageState();
}

class _DailyBoardPageState extends State<DailyBoardPage> {
  late Future<List<DailyBoardEntry>> _entries;

  @override
  void initState() {
    super.initState();
    _entries = context.read<DailyChallengeService>().topEntries();
  }

  Future<void> _share(AppLocalizations l10n) async {
    final daily = context.read<DailyChallengeService>();
    final text = l10n.shareText(
      DailyChallenge.todayId(),
      daily.lastGrid,
      daily.lastCorrect,
      DailyChallenge.questionCount,
      daily.streak,
    );

    // Clipboard rather than a share sheet: no extra dependency, and pasting is
    // what people do with these anyway.
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final daily = context.watch<DailyChallengeService>();
    final myUid = context.watch<AuthService>().uid;

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      body: Column(
        children: [
          // ── Header ──
          DecoratedBox(
            decoration: const BoxDecoration(gradient: AppColors.gradientDaily),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 20, AppSpace.l),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.todayBoard,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            DailyChallenge.todayId(),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Your result ──
          if (daily.playedToday)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, AppSpace.l, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(AppSpace.l),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(AppRadius.l),
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      daily.lastGrid,
                      style: const TextStyle(fontSize: 22, letterSpacing: 2),
                    ),
                    const SizedBox(height: AppSpace.s),
                    Text(
                      '${daily.lastCorrect}/${DailyChallenge.questionCount}'
                      '${daily.todayRank != null ? '  ·  ${l10n.yourRank} #${daily.todayRank}' : ''}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkOf(context),
                      ),
                    ),
                    const SizedBox(height: AppSpace.m),
                    ChunkyButton(
                      label: l10n.shareResult,
                      icon: Icons.ios_share_rounded,
                      height: 48,
                      fontSize: 15,
                      onPressed: () => _share(l10n),
                    ),
                  ],
                ),
              ),
            ),

          // ── Board ──
          Expanded(
            child: FutureBuilder<List<DailyBoardEntry>>(
              future: _entries,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final entries = snapshot.data ?? const <DailyBoardEntry>[];
                if (entries.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.xxl),
                      child: Text(
                        l10n.noEntriesYet,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.inkSoftOf(context)),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpace.s),
                  itemBuilder: (context, i) {
                    final e = entries[i];
                    final isMe = e.uid == myUid;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.l, vertical: AppSpace.m),
                      decoration: BoxDecoration(
                        color: isMe
                            ? AppColors.primary.withOpacity(0.12)
                            : AppColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(AppRadius.m),
                        border: Border.all(
                          color: isMe
                              ? AppColors.primary
                              : AppColors.borderOf(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkSoftOf(context),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              e.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkOf(context),
                              ),
                            ),
                          ),
                          Text(
                            '${e.correct}/${DailyChallenge.questionCount}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
