import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';

class DailyBonusScreen extends StatefulWidget {
  const DailyBonusScreen({super.key});

  @override
  State<DailyBonusScreen> createState() => _DailyBonusScreenState();
}

class _DailyBonusScreenState extends State<DailyBonusScreen> {
  bool _loading = true;
  bool _claiming = false;
  bool _claimedToday = false;
  int _streakCount = 0;
  int _nextDay = 1;
  List<Map<String, dynamic>> _days = [];

  @override
  void initState() {
    super.initState();
    _loadBonusStatus();
  }

  Future<void> _loadBonusStatus() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient().dio.get('/bonuses/daily');
      if (!mounted) return;
      final data = (res.data['data'] as Map<String, dynamic>?) ?? {};
      final rawDays = (data['days'] as List<dynamic>? ?? []);
      setState(() {
        _claimedToday = data['claimedToday'] == true;
        _streakCount = (data['streakCount'] as num?)?.toInt() ?? 0;
        _nextDay = (data['nextDay'] as num?)?.toInt() ?? 1;
        _days = rawDays.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _claimDailyBonus() async {
    if (_claiming || _claimedToday) return;
    setState(() => _claiming = true);
    try {
      final res = await ApiClient().dio.post('/bonuses/daily/claim');
      if (!mounted) return;
      final msg = res.data['message']?.toString() ?? 'Bonis chak jou reklame!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: const Color(0xFF1DB954), content: Text(msg)),
      );
      await _loadBonusStatus();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Color(0xFFD32F2F), content: Text('Pa t ka reklame bonis la kounye a.')),
        );
      }
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D6EFD), Color(0xFF063DB5), Color(0xFF031A66)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.maybePop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                          ),
                          border: Border.all(color: const Color(0xFFFFF59D), width: 2),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF06237A), size: 22),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF082D86)]),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                      ),
                      child: const Text(
                        'Bonis Chak Jou',
                        style: TextStyle(color: Color(0xFFFFE047), fontSize: 17, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF082D86),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                      ),
                      child: const Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFD11A), size: 24),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)))
                    : RefreshIndicator(
                        onRefresh: _loadBonusStatus,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF041957)]),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE52521),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                                    ),
                                    child: const Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFDF3B), size: 32),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Seri Koneksyon: $_streakCount / 7 Jou',
                                          style: const TextStyle(color: Color(0xFFFFE047), fontSize: 16, fontWeight: FontWeight.w900),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _claimedToday
                                              ? 'Ou deja reklame bonis jodi a. Tounen demen pou kontinye seri a!'
                                              : 'Reklame rekonpans Jou $_nextDay la kounye a pou ogmante XP ou.',
                                          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: 1.35,
                              ),
                              itemCount: _days.length,
                              itemBuilder: (_, idx) {
                                final dItem = _days[idx];
                                final dayNum = (dItem['day'] as num?)?.toInt() ?? (idx + 1);
                                final xpVal = (dItem['xp'] as num?)?.toInt() ?? 0;
                                final bonusVal = (dItem['bonus'] as num?)?.toInt() ?? 0;
                                final isClaimed = dItem['claimed'] == true;
                                final isToday = dItem['isToday'] == true;

                                return Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isToday && !_claimedToday
                                          ? const [Color(0xFF1565C0), Color(0xFF072C82)]
                                          : const [Color(0xFF09318A), Color(0xFF04174E)],
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: isToday ? const Color(0xFFFFD11A) : const Color(0xFF64B5F6),
                                      width: isToday ? 2.2 : 1.4,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Jou $dayNum',
                                            style: const TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w900, fontSize: 14),
                                          ),
                                          Icon(
                                            isClaimed ? Icons.check_circle_rounded : Icons.card_giftcard_rounded,
                                            color: isClaimed ? const Color(0xFF4ADE80) : const Color(0xFFFFD11A),
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '+$xpVal XP',
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                                      ),
                                      Text(
                                        bonusVal > 0 ? '+$bonusVal HTG Bous' : 'Rekonpans XP',
                                        style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 18),
                            GestureDetector(
                              onTap: _claimedToday || _claiming ? null : _claimDailyBonus,
                              child: Container(
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: _claimedToday
                                        ? const [Color(0xFF475569), Color(0xFF334155)]
                                        : const [Color(0xFFFFE548), Color(0xFFFFA800)],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: const Color(0xFFFFF59D), width: 1.8),
                                ),
                                alignment: Alignment.center,
                                child: _claiming
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(color: Color(0xFF061E63), strokeWidth: 2.5),
                                      )
                                    : Text(
                                        _claimedToday ? 'Deja Reklame Jodi A' : 'Reklame Bonis Jodi A',
                                        style: TextStyle(
                                          color: _claimedToday ? Colors.white70 : const Color(0xFF061E63),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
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
        ),
      ),
    );
  }
}