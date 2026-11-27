import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';

class PlayerStatsScreen extends StatefulWidget {
  const PlayerStatsScreen({super.key});

  @override
  State<PlayerStatsScreen> createState() => _PlayerStatsScreenState();
}

class _PlayerStatsScreenState extends State<PlayerStatsScreen> {
  List<dynamic> _history = [];
  int _titlesFirst = 0;
  int _titlesSecond = 0;
  int _titlesThird = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  int _xpThresholdForLevel(int lvl) {
    if (lvl <= 0) return 0;
    return 150 * lvl + 50 * lvl * lvl;
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      await Future.wait([
        context.read<AuthProvider>().refreshProfile(),
        context.read<WalletProvider>().fetchWallet(),
      ]);
      final results = await Future.wait([
        ApiClient().dio.get('/matches/history'),
        ApiClient().dio.get('/championships'),
      ]);
      final historyList = (results[0].data['data'] as List<dynamic>? ?? []);
      final champList = (results[1].data['data'] as List<dynamic>? ?? []);

      int t1 = 0;
      int t2 = 0;
      int t3 = 0;

      if (champList.isNotEmpty) {
        final firstChamp = champList.first as Map<String, dynamic>;
        final pStats = firstChamp['myProfileStats'] as Map<String, dynamic>?;
        if (pStats != null) {
          t1 = (pStats['titlesFirst'] as num?)?.toInt() ?? 0;
          t2 = (pStats['titlesSecond'] as num?)?.toInt() ?? 0;
          t3 = (pStats['titlesThird'] as num?)?.toInt() ?? 0;
        }
      }

      if (mounted) {
        setState(() {
          _history = historyList;
          _titlesFirst = t1;
          _titlesSecond = t2;
          _titlesThird = t3;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final wallet = context.watch<WalletProvider>().wallet;

    final name = (user?.fullName.isNotEmpty ?? false)
        ? user!.fullName
        : (user?.username ?? 'Jwè Lido Lakay');
    final xp = user?.xp ?? 0;
    final wins = user?.wins ?? 0;
    final losses = user?.losses ?? 0;
    final totalGames = wins + losses;
    final winRate = totalGames > 0 ? ((wins / totalGames) * 100).round() : 0;

    final rawLevel = user?.level ?? 0;
    final hasStarted = xp > 0 || totalGames > 0;
    final level = hasStarted ? (rawLevel > 0 ? rawLevel : 1) : 0;

    final prevReq = level <= 1 ? 0 : _xpThresholdForLevel(level - 1);
    final nextReq = level <= 0 ? 200 : _xpThresholdForLevel(level);
    final span = (nextReq - prevReq) > 0 ? (nextReq - prevReq) : 200;
    final xpInSpan = (xp - prevReq).clamp(0, span);
    final xpRemaining = (nextReq - xp).clamp(0, span);
    final xpProgress = hasStarted ? (xpInSpan / span).clamp(0.03, 1.0) : 0.0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B46C8), Color(0xFF062A8E), Color(0xFF03175E)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.maybePop(context),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)]),
                          border: Border.all(color: Colors.white, width: 1.8),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF06237A), size: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Statistik & Palmarès Mwen',
                        style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0A389E), Color(0xFF041957)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: const Color(0xFF1565C0),
                                  backgroundImage: AppConstants.resolveMediaUrl(user?.avatarUrl).isNotEmpty
                                      ? NetworkImage(AppConstants.resolveMediaUrl(user?.avatarUrl))
                                      : null,
                                  child: AppConstants.resolveMediaUrl(user?.avatarUrl).isEmpty
                                      ? Text(
                                          name.substring(0, 1).toUpperCase(),
                                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                                      ),
                                      const SizedBox(height: 3),
                                      const Text(
                                        'Manm depi 2026',
                                        style: TextStyle(color: Color(0xFF90CAF9), fontSize: 12, fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFA800)]),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              level > 0 ? 'NIVO $level' : 'POKO GEN NIVO',
                                              style: const TextStyle(color: Color(0xFF061E63), fontWeight: FontWeight.w900, fontSize: 12),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '$xp XP Total',
                                            style: const TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w800, fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  hasStarted
                                      ? 'Pwogresyon Nivo $level -> ${level + 1}'
                                      : 'Kòmanse jwe pou debloke nivo',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  hasStarted
                                      ? '$xpInSpan / $span XP ($xpRemaining XP rete)'
                                      : '0 / 200 XP',
                                  style: const TextStyle(color: Color(0xFFFFE047), fontSize: 11.5, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: xpProgress,
                                minHeight: 11,
                                backgroundColor: const Color(0xFF03113B),
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFFD11A)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF041957).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFFFD11A), width: 1.6),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD11A), size: 22),
                                SizedBox(width: 8),
                                Text(
                                  'Palmarès Tit Chanpyona Mwen',
                                  style: TextStyle(color: Color(0xFFFFE047), fontSize: 15, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _titleBadge('Chanpyon (1ye)', '$_titlesFirst fwa', const Color(0xFFFFD11A)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _titleBadge('Dezyèm (2yèm)', '$_titlesSecond fwa', const Color(0xFFCFD8DC)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _titleBadge('Twazyèm (3yèm)', '$_titlesThird fwa', const Color(0xFFFFB74D)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _statBox(
                              title: 'Total Pati',
                              value: '$totalGames',
                              icon: Icons.casino_rounded,
                              accent: const Color(0xFF40C4FF),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _statBox(
                              title: 'Pousantaj',
                              value: '$winRate%',
                              icon: Icons.trending_up_rounded,
                              accent: const Color(0xFF4ADE80),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _statBox(
                              title: 'Viktwa / Defèt',
                              value: '$wins G - $losses P',
                              icon: Icons.emoji_events_rounded,
                              accent: const Color(0xFFFFD11A),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _statBox(
                              title: 'Total HTG Genyen',
                              value: '${(wallet?.totalWon ?? 0).toStringAsFixed(0)} HTG',
                              icon: Icons.account_balance_wallet_rounded,
                              accent: const Color(0xFFFFAB40),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Row(
                        children: [
                          Icon(Icons.history_rounded, color: Color(0xFFFFD11A), size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Dènye Match & Pwen XP Ou Fè',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A))),
                        )
                      else if (_history.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFF041957).withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Text(
                            'Ou poko fini okenn match.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70, fontSize: 13.5),
                          ),
                        )
                      else
                        ..._history.map((raw) {
                          final item = raw as Map<String, dynamic>;
                          final match = item['match'] as Map<String, dynamic>? ?? {};
                          final isWinner = item['isWinner'] == true;
                          final status = match['status']?.toString() ?? 'COMPLETED';
                          final bet = double.tryParse(match['betAmount']?.toString() ?? '0') ?? 0;
                          final payout = double.tryParse(match['winnerPayout']?.toString() ?? '0') ?? 0;
                          final isFree = bet <= 0;
                          final xpEarned = status != 'COMPLETED'
                              ? 0
                              : (isFree
                                  ? (isWinner ? 15 : 5)
                                  : (isWinner ? (50 + (bet * 0.1).round()) : 15));
                          final dt = DateTime.tryParse(item['joinedAt']?.toString() ?? '')?.toLocal();
                          final dateStr = dt != null ? DateFormat('dd/MM/yyyy - HH:mm').format(dt) : '';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: const Color(0xFF041957).withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isWinner ? const Color(0xFF4ADE80) : Colors.white24,
                                width: isWinner ? 1.6 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: isWinner
                                      ? const Color(0xFF1DB954).withValues(alpha: 0.25)
                                      : Colors.red.withValues(alpha: 0.2),
                                  child: Icon(
                                    isWinner ? Icons.emoji_events_rounded : Icons.sports_score_rounded,
                                    color: isWinner ? const Color(0xFFFFD11A) : Colors.white70,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${isWinner ? 'Viktwa' : 'Defèt'} - ${isFree ? 'Pati Gratis' : 'Miz ${bet.toInt()} HTG'}',
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Sal #${match['roomCode'] ?? ''} - $dateStr',
                                        style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD11A).withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: const Color(0xFFFFD11A)),
                                      ),
                                      child: Text(
                                        '+$xpEarned XP',
                                        style: const TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w900, fontSize: 12),
                                      ),
                                    ),
                                    if (!isFree && isWinner) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        '+${payout.toStringAsFixed(0)} HTG',
                                        style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.w900, fontSize: 11.5),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titleBadge(String label, String countText, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          Icon(Icons.emoji_events_rounded, color: color, size: 22),
          const SizedBox(height: 4),
          Text(
            countText,
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _statBox({
    required String title,
    required String value,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF041957).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}