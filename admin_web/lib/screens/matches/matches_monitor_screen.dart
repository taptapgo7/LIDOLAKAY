import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_dashboard_provider.dart';

class MatchesMonitorScreen extends StatefulWidget {
  const MatchesMonitorScreen({super.key});

  @override
  State<MatchesMonitorScreen> createState() => _MatchesMonitorScreenState();
}

class _MatchesMonitorScreenState extends State<MatchesMonitorScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminDashboardProvider>().fetchMatches();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dp = context.watch<AdminDashboardProvider>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Kontwòl Pati Lido & Komisyon', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => dp.fetchMatches(),
                icon: const Icon(Icons.refresh),
                label: const Text('Actualize'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.builder(
              itemCount: dp.matches.length,
              itemBuilder: (context, index) {
                final m = dp.matches[index];
                final winner = m['winner'] as Map<String, dynamic>?;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      'Sal #${m['roomCode']} (${m['maxPlayers']} Jwè) — Miz: ${m['betAmount']} HTG',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Estati: ${m['status']} • Po Total: ${m['totalPot']} HTG • Komisyon 10%: ${m['platformFee']} HTG • Gayan: ${winner?['username'] ?? '-'}',
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}