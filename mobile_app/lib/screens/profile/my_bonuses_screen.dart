import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';

class MyBonusesScreen extends StatefulWidget {
  const MyBonusesScreen({super.key});

  @override
  State<MyBonusesScreen> createState() => _MyBonusesScreenState();
}

class _MyBonusesScreenState extends State<MyBonusesScreen> {
  List<dynamic> _bonusItems = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBonuses();
  }

  Future<void> _loadBonuses() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient().dio.get('/notifications');
      final rawList = (res.data['data'] as List<dynamic>? ?? []);
      final filtered = rawList.where((raw) {
        final item = raw as Map<String, dynamic>;
        final txt = '${item['title'] ?? ''} ${item['body'] ?? ''} ${item['type'] ?? ''}'.toLowerCase();
        return txt.contains('bonis') || txt.contains('bonus') || txt.contains('misyon') || txt.contains('parennaj') || txt.contains('envit');
      }).toList();

      if (mounted) {
        setState(() {
          _bonusItems = filtered;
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
    final refCode = user?.referralCode ?? '';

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
                        'Bonis Mwen Yo',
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
              if (refCode.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF041957)]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bonis Envite Zanmi & Misyon',
                          style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w900, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Pataje kòd parennaj ou a oswa akonpli misyon sou platfòm nan pou resevwa bonis ou yo:',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              refCode,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1.4),
                            ),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: refCode));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(backgroundColor: Color(0xFF1DB954), content: Text('Kòd parennaj kopye!')),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)]),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Text(
                                  'Kopye Kòd',
                                  style: TextStyle(color: Color(0xFF061E63), fontWeight: FontWeight.w900, fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)))
                    : RefreshIndicator(
                        onRefresh: _loadBonuses,
                        child: _bonusItems.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(24),
                                children: [
                                  const SizedBox(height: 40),
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF041957).withValues(alpha: 0.88),
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                                    ),
                                    child: const Column(
                                      children: [
                                        Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFD11A), size: 46),
                                        SizedBox(height: 10),
                                        Text(
                                          'Poko gen bonis ki atribye',
                                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                                        ),
                                        SizedBox(height: 6),
                                        Text(
                                          'Lè yon zanmi enskri ak kòd ou a oswa lè w akonpli yon misyon, bonis ou a ap parèt isit la.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(color: Colors.white70, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                                itemCount: _bonusItems.length,
                                itemBuilder: (_, idx) {
                                  final item = _bonusItems[idx] as Map<String, dynamic>;
                                  final dt = DateTime.tryParse(item['createdAt']?.toString() ?? '')?.toLocal();
                                  final dateStr = dt != null ? DateFormat('dd/MM/yyyy • HH:mm').format(dt) : '';

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF041957)]),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFFFFD11A), width: 1.6),
                                    ),
                                    child: Row(
                                      children: [
                                        const CircleAvatar(
                                          backgroundColor: Color(0xFFFFD11A),
                                          child: Icon(Icons.card_giftcard_rounded, color: Color(0xFF061E63)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item['title']?.toString() ?? 'Bonis Lido Lakay',
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14.5),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                item['body']?.toString() ?? '',
                                                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                              ),
                                              if (dateStr.isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  dateStr,
                                                  style: const TextStyle(color: Color(0xFFFFE047), fontSize: 11),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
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