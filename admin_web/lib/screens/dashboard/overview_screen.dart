import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/admin_theme.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../widgets/stat_card.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminDashboardProvider>().fetchOverview();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dp = context.watch<AdminDashboardProvider>();
    final s = dp.stats;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Apèsi Jeneral & Revni Platfòm nan',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => dp.fetchOverview(),
                icon: const Icon(Icons.refresh),
                label: const Text('Actualize'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (dp.isLoading && s == null)
            const Center(child: CircularProgressIndicator())
          else
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 380,
                  mainAxisExtent: 118,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                ),
                itemCount: 9,
                itemBuilder: (context, index) {
                  final cards = [
                    StatCard(
                      title: 'Pwofi Komisyon (10%)',
                      value: '${(s?.totalPlatformRevenue ?? 0).toStringAsFixed(2)} HTG',
                      icon: Icons.monetization_on,
                      accentColor: AdminTheme.goldPrimary,
                    ),
                    StatCard(
                      title: 'Volim Total Parye',
                      value: '${(s?.totalVolumeWagered ?? 0).toStringAsFixed(2)} HTG',
                      icon: Icons.casino,
                      accentColor: AdminTheme.ludoGreen,
                    ),
                    StatCard(
                      title: 'Total Jwè Enskri',
                      value: '${s?.totalUsers ?? 0}',
                      icon: Icons.people,
                      accentColor: AdminTheme.ludoBlue,
                    ),
                    StatCard(
                      title: 'Depo an Atant Validasyon',
                      value: '${s?.pendingDeposits ?? 0}',
                      icon: Icons.south_west,
                      accentColor: Colors.orangeAccent,
                    ),
                    StatCard(
                      title: 'Retrè an Atant Peman',
                      value: '${s?.pendingWithdrawals ?? 0}',
                      icon: Icons.north_east,
                      accentColor: AdminTheme.ludoRed,
                    ),
                    StatCard(
                      title: 'Dosye KYC an Atant',
                      value: '${s?.pendingKycs ?? 0}',
                      icon: Icons.verified_user,
                      accentColor: Colors.cyanAccent,
                    ),
                    StatCard(
                      title: 'Total Depo Valide',
                      value: '${(s?.totalDeposits ?? 0).toStringAsFixed(0)} HTG',
                      icon: Icons.account_balance_wallet,
                      accentColor: AdminTheme.ludoGreen,
                    ),
                    StatCard(
                      title: 'Total Retrè Peye',
                      value: '${(s?.totalWithdrawals ?? 0).toStringAsFixed(0)} HTG',
                      icon: Icons.payments,
                      accentColor: Colors.purpleAccent,
                    ),
                    StatCard(
                      title: 'Pati Aktif Kounye a',
                      value: '${s?.activeMatches ?? 0}',
                      icon: Icons.sports_esports,
                      accentColor: AdminTheme.goldPrimary,
                    ),
                  ];
                  return cards[index];
                },
              ),
            ),
        ],
      ),
    );
  }
}