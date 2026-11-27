import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../providers/support_provider.dart';
import '../community/community_chat_screen.dart';
import 'help_center_screen.dart';
import 'live_chat_screen.dart';

class SupportHubScreen extends StatefulWidget {
  const SupportHubScreen({super.key});

  @override
  State<SupportHubScreen> createState() => _SupportHubScreenState();
}

class _SupportHubScreenState extends State<SupportHubScreen> {
  int _onlinePlayersCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchOnlineActivity();
  }

  Future<void> _fetchOnlineActivity() async {
    try {
      final res = await ApiClient().dio.get('/matches/open');
      final openMatches = (res.data['data'] as List<dynamic>? ?? []);
      final uniquePlayerIds = <String>{};
      for (final m in openMatches) {
        final players = (m['players'] as List<dynamic>? ?? []);
        for (final p in players) {
          final uid = p['userId']?.toString() ?? '';
          if (uid.isNotEmpty) uniquePlayerIds.add(uid);
        }
      }
      if (mounted) {
        setState(() {
          _onlinePlayersCount = uniquePlayerIds.length;
        });
      }
    } catch (_) {}
  }

  void _openLeaveMessageDialog() {
    final msgCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF071B54),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Kite yon Mesaj pou Ekip Lido Lakay',
              style: TextStyle(color: Color(0xFFFFD11A), fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ekri kesyon, sijesyon, oswa pwoblèm ou rankontre a.',
              style: TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: msgCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Ekri mesaj ou isit la...',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF061A52),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: () {
                final text = msgCtrl.text.trim();
                if (text.isEmpty) return;
                context.read<SupportProvider>().sendMessage(text);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Color(0xFF1DB954),
                    content: Text('Mesaj ou a voye bay ekip sipò Lido Lakay la!'),
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded),
              label: const Text('Voye Mesaj la Kounye a', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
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
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 3)),
                          ],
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
                        'Sant Sipò VIP',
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
                      child: const Icon(Icons.headset_mic_rounded, color: Color(0xFFFFD11A), size: 24),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _fetchOnlineActivity,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0A389E), Color(0xFF041957)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFF4ADE80), width: 2.2),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 5)),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(colors: [Color(0xFF4ADE80), Color(0xFF16A34A)]),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.wifi_tethering_rounded, color: Colors.white, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 10,
                                        height: 10,
                                        decoration: const BoxDecoration(color: Color(0xFF4ADE80), shape: BoxShape.circle),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '$_onlinePlayersCount Jwè An Liy nan Sal yo',
                                          style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    'Sèvè Lido Lakay aktif • Ajan disponib',
                                    style: TextStyle(color: Color(0xFFBBF7D0), fontSize: 12, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _lobbyStyleSupportTile(
                              title: 'Fowòm',
                              subtitle: 'Kominote An Dirèk',
                              icon: Icons.forum_rounded,
                              topColor: const Color(0xFF29B6F6),
                              bottomColor: const Color(0xFF0277BD),
                              borderColor: const Color(0xFF81D4FA),
                              badgeIcon: Icons.groups_rounded,
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunityChatScreen())),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _lobbyStyleSupportTile(
                              title: 'Ajan Dirèk',
                              subtitle: 'Chat Live 24/7',
                              icon: Icons.support_agent_rounded,
                              topColor: const Color(0xFF66BB6A),
                              bottomColor: const Color(0xFF1B5E20),
                              borderColor: const Color(0xFFA5D6A7),
                              badgeIcon: Icons.verified_user_rounded,
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveChatScreen())),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _lobbyStyleSupportTile(
                              title: 'Kite Mesaj',
                              subtitle: 'Ekri Administrasyon',
                              icon: Icons.mark_email_unread_rounded,
                              topColor: const Color(0xFFFFB74D),
                              bottomColor: const Color(0xFFE65100),
                              borderColor: const Color(0xFFFFE082),
                              badgeIcon: Icons.send_rounded,
                              onTap: _openLeaveMessageDialog,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _lobbyStyleSupportTile(
                              title: 'Fwa o Kesyon',
                              subtitle: 'Gid & Règ Jwèt la',
                              icon: Icons.quiz_rounded,
                              topColor: const Color(0xFFBA68C8),
                              bottomColor: const Color(0xFF4A148C),
                              borderColor: const Color(0xFFE1BEE7),
                              badgeIcon: Icons.help_center_rounded,
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen())),
                            ),
                          ),
                        ],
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

  Widget _lobbyStyleSupportTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color topColor,
    required Color bottomColor,
    required Color borderColor,
    required IconData badgeIcon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 172,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: bottomColor.withValues(alpha: 0.7),
              offset: const Offset(0, 6),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              offset: const Offset(0, 10),
              blurRadius: 12,
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topColor, bottomColor],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 2.4),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.3),
                        colors: [Colors.white, Colors.white.withValues(alpha: 0.85), borderColor],
                      ),
                      border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Icon(icon, color: bottomColor, size: 36),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFD11A),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Icon(badgeIcon, color: const Color(0xFF061E63), size: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Colors.black45, offset: Offset(0, 2), blurRadius: 3)],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}