import 'package:flutter/material.dart';
import '../../core/network/admin_api_client.dart';
import '../../core/theme/admin_theme.dart';

class AdminChampionshipsScreen extends StatefulWidget {
  const AdminChampionshipsScreen({super.key});

  @override
  State<AdminChampionshipsScreen> createState() => _AdminChampionshipsScreenState();
}

class _AdminChampionshipsScreenState extends State<AdminChampionshipsScreen> {
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await AdminApiClient().dio.get('/admin/championships');
      if (mounted) {
        setState(() {
          _items = (res.data['data'] as List<dynamic>? ?? []);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _advanceGold(String id) async {
    try {
      await AdminApiClient().dio.post('/admin/championships/$id/advance-gold');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Faz Lò Chanpyona a avanse avèk siksè!')),
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pa t ka avanse chanpyona sa a kounye a.')),
      );
    }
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
              const Text('Jesyon Chanpyona & Poul yo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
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
                : _items.isEmpty
                    ? const Center(child: Text('Pa gen chanpyona anrejistre pou kounye a.', style: TextStyle(color: Colors.white70)))
                    : ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (_, idx) {
                          final c = _items[idx] as Map<String, dynamic>;
                          final count = (c['_count'] as Map<String, dynamic>?)?['participants'] ?? 0;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AdminTheme.cardNavy,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AdminTheme.goldPrimary.withValues(alpha: 0.6)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.emoji_events_rounded, color: AdminTheme.goldPrimary, size: 32),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c['title']?.toString() ?? 'Chanpyona',
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Frè: ${c['entryFee'] ?? 0} HTG | Patisipan: $count | Estati: ${c['status'] ?? ''}',
                                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: () => _advanceGold(c['id'].toString()),
                                  child: const Text('Avanse Faz Lò'),
                                ),
                              ],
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