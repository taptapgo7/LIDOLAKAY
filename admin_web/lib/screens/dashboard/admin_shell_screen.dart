import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_auth_provider.dart';
import '../../widgets/admin_sidebar.dart';
import '../auth/admin_login_screen.dart';
import '../agents/authorized_agents_screen.dart';
import '../cabins/cabins_manage_screen.dart';
import '../events/admin_events_screen.dart';
import '../finance/deposits_manage_screen.dart';
import '../finance/withdrawals_manage_screen.dart';
import '../kyc/kyc_review_screen.dart';
import '../matches/matches_monitor_screen.dart';
import '../operations/admin_championships_screen.dart';
import '../operations/admin_community_bonuses_screen.dart';
import '../support/admin_live_chat_screen.dart';
import '../users/users_manage_screen.dart';
import 'overview_screen.dart';

class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({super.key});

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    OverviewScreen(),
    DepositsManageScreen(),
    WithdrawalsManageScreen(),
    KycReviewScreen(),
    UsersManageScreen(),
    MatchesMonitorScreen(),
    AdminLiveChatScreen(),
    AdminEventsScreen(),
    AdminChampionshipsScreen(),
    AdminCommunityAndBonusesScreen(),
    CabinsManageScreen(),
    AuthorizedAgentsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          AdminSidebar(
            selectedIndex: _selectedIndex,
            onSelect: (idx) => setState(() => _selectedIndex = idx),
            onLogout: () async {
              await context.read<AdminAuthProvider>().logout();
              if (!context.mounted) {
                return;
              }
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminLoginScreen()));
            },
          ),
          Expanded(child: _pages[_selectedIndex]),
        ],
      ),
    );
  }
}