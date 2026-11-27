import 'package:flutter/material.dart';
import '../../core/network/admin_api_client.dart';
import '../../core/theme/admin_theme.dart';

class AdminCommunityAndBonusesScreen extends StatefulWidget {
  const AdminCommunityAndBonusesScreen({super.key});

  @override
  State<AdminCommunityAndBonusesScreen> createState() => _AdminCommunityAndBonusesScreenState();
}

class _AdminCommunityAndBonusesScreenState extends State<AdminCommunityAndBonusesScreen> {
  List<dynamic> _claims = [];
  List<dynamic> _messages = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        AdminApiClient().dio.get('/admin/daily-bonuses'),
        AdminApiClient().dio.get('/admin/community/messages'),
      ]);
      if (mounted) {
        setState(() {
          _claims = (results[0].data['data'] as List<dynamic>? ?? []);
          _messages = (results[1].data['data'] as List<dynamic>? ?? []);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteMessage(String id) async {
    try {
      await AdminApiClient().dio.delete('/admin/community/messages/$id');
      await _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Bonis Chak Jou & Modération Kominote', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Actualize'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AdminTheme.cardNavy,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AdminTheme.goldPrimary.withValues(alpha: 0.5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Dènye Bonis Chak Jou Reklame', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary)),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _claims.isEmpty
                                    ? const Center(child: Text('Okenn reklamasyon bonis poko fèt.', style: TextStyle(color: Colors.white70)))
                                    : ListView.builder(
                                        itemCount: _claims.length,
                                        itemBuilder: (_, i) {
                                          final item = _claims[i] as Map<String, dynamic>;
                                          final u = item['user'] as Map<String, dynamic>? ?? {};
                                          return ListTile(
                                            dense: true,
                                            leading: const Icon(Icons.card_giftcard, color: AdminTheme.goldPrimary),
                                            title: Text('${u['fullName'] ?? u['username'] ?? 'Jwè'} (Jou ${item['streakDay']})'),
                                            subtitle: Text('+${item['xpAwarded']} XP | +${item['bonusCredit']} HTG | ${item['claimedDateKey']}'),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AdminTheme.cardNavy,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Fowòm Kominote (Modération)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _messages.isEmpty
                                    ? const Center(child: Text('Pa gen mesaj nan fowòm nan.', style: TextStyle(color: Colors.white70)))
                                    : ListView.builder(
                                        itemCount: _messages.length,
                                        itemBuilder: (_, i) {
                                          final m = _messages[i] as Map<String, dynamic>;
                                          final u = m['user'] as Map<String, dynamic>? ?? {};
                                          return ListTile(
                                            dense: true,
                                            title: Text('${u['fullName'] ?? u['username'] ?? 'Jwè'}'),
                                            subtitle: Text(m['content']?.toString() ?? m['emoji']?.toString() ?? ''),
                                            trailing: IconButton(
                                              icon: const Icon(Icons.delete_outline, color: AdminTheme.ludoRed),
                                              onPressed: () => _deleteMessage(m['id'].toString()),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}