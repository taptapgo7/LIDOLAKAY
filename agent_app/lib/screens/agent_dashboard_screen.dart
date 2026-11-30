import 'agent_withdraw_screen.dart';
import 'agent_reports_screen.dart';
import 'agent_support_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_profile.dart';
import '../services/firebase_agent_service.dart';
import '../widgets/agent_home_sections.dart';
import 'agent_deposit_screen.dart';

class AgentDashboardScreen extends StatefulWidget {
  final VoidCallback onLogout;
  final VoidCallback? onReplayIntro;

  const AgentDashboardScreen({
    super.key,
    required this.onLogout,
    this.onReplayIntro,
  });

  @override
  State<AgentDashboardScreen> createState() => _AgentDashboardScreenState();
}

class _AgentDashboardScreenState extends State<AgentDashboardScreen> {
  String _docId = '';
  String _fallbackName = 'Ajan';
  String _fallbackCode = '';
  String _fallbackTier = 'BRONZE';
  bool _hideBalance = false;
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _docId = prefs.getString('agent_doc_id') ?? prefs.getString('agent_auth_token') ?? '';
      _fallbackName = prefs.getString('agent_display_name') ?? 'Ajan';
      _fallbackCode = prefs.getString('agent_code') ?? '';
      _fallbackTier = prefs.getString('agent_tier') ?? 'BRONZE';
    });
  }

  void _showDetailsModal(AgentProfile profile) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF072263),
        title: const Text('Detay Kont Ajan', style: TextStyle(color: Color(0xFFFFD426))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Non: ${profile.name}', style: const TextStyle(color: Colors.white)),
            Text('Kòd: ${profile.code}', style: const TextStyle(color: Colors.white)),
            Text('Plan aktif: ${profile.tierLabel} (${profile.tier})', style: const TextStyle(color: Color(0xFFFFD426))),
            Text('Balans App: ${profile.appBalance.toStringAsFixed(2)} HTG', style: const TextStyle(color: Colors.white)),
            Text('Kès Kabin: ${profile.cashBoxBalance.toStringAsFixed(2)} HTG', style: const TextStyle(color: Colors.white)),
            Text('Estati: ${profile.status}', style: const TextStyle(color: Colors.white)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFFFFD426))),
          ),
        ],
      ),
    );
  }

  void _showActionNotice(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label — Fonksyon an pare sou kont ajan an.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AgentProfile?>(
      stream: FirebaseAgentService.instance.watchAgentProfile(
        _docId,
        fallbackTier: _fallbackTier,
        fallbackName: _fallbackName,
        fallbackCode: _fallbackCode,
      ),
      builder: (context, snapshot) {
        final profile = snapshot.data ??
            AgentProfile(
              docId: _docId,
              name: _fallbackName,
              code: _fallbackCode,
              username: '',
              tier: _fallbackTier,
              status: 'APWOUVE',
              appBalance: 25000,
              cashBoxBalance: 25000,
            );

        return Scaffold(
          bottomNavigationBar: AgentBottomNavBar(
            currentIndex: _navIndex,
            onTap: (i) => setState(() => _navIndex = i),
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1A6DFF),
                  Color(0xFF06236B),
                  Color(0xFF03123A),
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AgentHomeHeader(
                      onMenuTap: () => _showDetailsModal(profile),
                      onNotificationsTap: () => _showActionNotice('Notifikasyon'),
                    ),
                    const SizedBox(height: 12),
                    AgentWelcomeBanner(profile: profile),
                    const SizedBox(height: 12),
                    AgentBalanceCard(
                      profile: profile,
                      hidden: _hideBalance,
                      onToggleHidden: () => setState(() => _hideBalance = !_hideBalance),
                      onViewDetails: () => _showDetailsModal(profile),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: AgentActionTile(
                            title: 'Depo',
                            subtitle: 'Ajoute lajan\nnan kont ou',
                            icon: Icons.download,
                            gradientColors: const [Color(0xFF22C55E), Color(0xFF15803D)],
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AgentDepositScreen(profile: profile),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AgentActionTile(
                            title: 'Retrè',
                            subtitle: 'Rete lajan ou\nsan pwoblèm',
                            icon: Icons.upload,
                            gradientColors: const [Color(0xFFF97316), Color(0xFFC2410C)],
                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AgentWithdrawScreen(profile: profile))),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AgentActionTile(
                            title: 'Rapò',
                            subtitle: 'Gade aktivite\nou yo',
                            icon: Icons.bar_chart,
                            gradientColors: const [Color(0xFFA855F7), Color(0xFF6D28D9)],
                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AgentReportsScreen(profile: profile))),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AgentActionTile(
                            title: 'Sipò',
                            subtitle: '24/7',
                            icon: Icons.headset_mic,
                            gradientColors: const [Color(0xFF06B6D4), Color(0xFF0369A1)],
                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AgentSupportScreen())),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const AgentPromoBanner(),
                    const SizedBox(height: 12),
                    const AgentTrustBadgesRow(),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: widget.onLogout,
                        icon: const Icon(Icons.logout, color: Color(0xFFFFD426), size: 18),
                        label: const Text('Dekonekte', style: TextStyle(color: Color(0xFFFFD426))),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}