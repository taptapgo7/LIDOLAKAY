import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_client.dart';
import 'events_podium_screen.dart';

class PrizesFeedScreen extends StatefulWidget {
  const PrizesFeedScreen({super.key});

  @override
  State<PrizesFeedScreen> createState() => _PrizesFeedScreenState();
}

class _PrizesFeedScreenState extends State<PrizesFeedScreen> {
  List<dynamic> _championships = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPrizes();
  }

  Future<void> _loadPrizes() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient().dio.get('/championships');
      if (mounted) {
        setState(() {
          _championships = (res.data['data'] as List<dynamic>? ?? []);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(num value) {
    final s = value.round().toString();
    final b = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  String _fmtDate(dynamic iso) {
    if (iso == null) return 'Dat pa disponib';
    final dt = DateTime.tryParse(iso.toString())?.toLocal();
    if (dt == null) return 'Dat pa disponib';
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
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
                        'Gwo Gayan & Prim Chanpyona',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsPodiumScreen())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD11A),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Text(
                          'Enskri >',
                          style: TextStyle(color: Color(0xFF061E63), fontWeight: FontWeight.w900, fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)))
                    : RefreshIndicator(
                        onRefresh: _loadPrizes,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: _championships.length,
                          itemBuilder: (_, idx) {
                            final c = _championships[idx] as Map<String, dynamic>;
                            final title = c['title']?.toString() ?? 'Chanpyona Gold';
                            final p1 = (c['firstPrize'] as num?) ?? 0;
                            final p2 = (c['secondPrize'] as num?) ?? 0;
                            final p3 = (c['thirdPrize'] as num?) ?? 0;
                            final winners = (c['podiumWinners'] as List<dynamic>? ?? []);

                            return Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF0A389E), Color(0xFF041957)],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD11A), size: 24),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Prim: 1ye ${_fmt(p1)} HTG • 2yèm ${_fmt(p2)} HTG • 3yèm ${_fmt(p3)} HTG',
                                    style: const TextStyle(color: Color(0xFFFFE047), fontSize: 11.5, fontWeight: FontWeight.w800),
                                  ),
                                  const Divider(color: Colors.white24, height: 18),
                                  if (winners.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 8),
                                      child: Text(
                                        'Poko gen gayan final ki anrejistre pou chanpyona sa a.',
                                        style: TextStyle(color: Colors.white70, fontSize: 12.5, fontStyle: FontStyle.italic),
                                      ),
                                    )
                                  else
                                    ...winners.map((raw) {
                                      final w = raw as Map<String, dynamic>;
                                      final rank = (w['rank'] as num?)?.toInt() ?? 1;
                                      final prizeWon = (w['prizeWon'] as num?) ?? 0;
                                      final t1 = (w['titlesFirst'] as num?)?.toInt() ?? 0;
                                      final t2 = (w['titlesSecond'] as num?)?.toInt() ?? 0;
                                      final t3 = (w['titlesThird'] as num?)?.toInt() ?? 0;
                                      final medalLabel = rank == 1 ? '1ye Plas' : (rank == 2 ? '2yèm Plas' : '3yèm Plas');
                                      final badgeColor = rank == 1
                                          ? const Color(0xFFFFD11A)
                                          : (rank == 2 ? const Color(0xFFCFD8DC) : const Color(0xFFFFB74D));

                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 8),
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.25),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: badgeColor.withValues(alpha: 0.7)),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: badgeColor,
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Text(
                                                    medalLabel,
                                                    style: const TextStyle(color: Color(0xFF061E63), fontWeight: FontWeight.w900, fontSize: 11),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    w['fullName']?.toString() ?? 'Jwè',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                                                  ),
                                                ),
                                                Text(
                                                  '${_fmt(prizeWon)} HTG',
                                                  style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.w900, fontSize: 13.5),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              'Dat patisipasyon: ${_fmtDate(w['joinedAt'])}',
                                              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Palmarès Tit:  1ye: $t1 fwa  •  2yèm: $t2 fwa  •  3yèm: $t3 fwa',
                                              style: const TextStyle(color: Color(0xFFFFE047), fontSize: 11.5, fontWeight: FontWeight.w800),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            );
                          },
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