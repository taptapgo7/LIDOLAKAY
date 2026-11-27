import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../core/network/api_client.dart';

class CabinsScreen extends StatefulWidget {
  const CabinsScreen({super.key});

  @override
  State<CabinsScreen> createState() => _CabinsScreenState();
}

class _CabinsScreenState extends State<CabinsScreen> {
  bool _loading = true;
  String? _error;
  final List<Map<String, dynamic>> _cabins = [];

  @override
  void initState() {
    super.initState();
    _loadCabins();
  }

  Future<void> _loadCabins() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient().dio.get('/cabins');
      final raw = res.data;
      final dynamic source = raw is List ? raw : (raw is Map && raw['cabins'] is List ? raw['cabins'] : <dynamic>[]);
      _cabins.clear();
      if (source is List) {
        for (final item in source) {
          if (item is Map) {
            _cabins.add(Map<String, dynamic>.from(item));
          }
        }
      }
      setState(() {
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Enposib chaje lis kabin yo kounye a. Verifye koneksyon sèvè a.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final balance = context.watch<WalletProvider>().wallet?.balance ?? 0;
    final uname = user?.username ?? 'jwe';
    final phone = user?.phone ?? '';
    final balText = balance.toStringAsFixed(0);
    final errText = _error ?? '';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D6EFD), Color(0xFF0648C7), Color(0xFF032888)],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadCabins,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFFFD11A)),
                      ),
                      const Expanded(
                        child: Text(
                          'Kabin / Pwen Sèvis',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFFFFD11A), fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(
                        onPressed: _loadCabins,
                        icon: const Icon(Icons.refresh_rounded, color: Color(0xFFFFD11A)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF041957).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Idantifyan Kont Ou pou Kabin an (HTG)',
                          style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w900, fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Non itilizatè: @$uname',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        Text(
                          'Telefòn: $phone',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        Text(
                          'Balans aktyèl: $balText HTG',
                          style: const TextStyle(color: Color(0xFF1DB954), fontWeight: FontWeight.w900, fontSize: 15),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Ale nan yon kabin ki ajoute pa administratè a ak lajan kach (HTG) epi bay ajan kabin nan @non_itilizatè w la pou depo oswa retrè.',
                          style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Kabin Ofisyèl (Ajoute Nan Admin)',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: Color(0xFFFFD11A)))),
                  if (!_loading && _error != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF041957).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.amber),
                      ),
                      child: Text(errText, style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ),
                  if (!_loading && _error == null && _cabins.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF041957).withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Text(
                        'Okenn kabin poko aktif. Administratè a ap ajoute zòn, adrès, ak ajan kabin yo depi panèl Admin nan.',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  if (!_loading && _error == null)
                    ..._cabins.map((c) {
                      final name = (c['name'] ?? c['title'] ?? 'Kabin').toString();
                      final zone = (c['zone'] ?? c['city'] ?? '').toString();
                      final address = (c['address'] ?? '').toString();
                      final agent = (c['agentName'] ?? c['sellerName'] ?? c['agent'] ?? '').toString();
                      final hours = (c['hours'] ?? '').toString();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF041957).withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(color: Color(0xFFFFD11A), fontWeight: FontWeight.w900, fontSize: 15)),
                            if (zone.isNotEmpty || address.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Zòn / Adrès: $zone $address'.trim(), style: const TextStyle(color: Colors.white, fontSize: 13)),
                              ),
                            if (agent.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('Ajan / Moun ki vann: $agent', style: const TextStyle(color: Color(0xFF1DB954), fontWeight: FontWeight.w700, fontSize: 12.5)),
                              ),
                            if (hours.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(hours, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                              ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
