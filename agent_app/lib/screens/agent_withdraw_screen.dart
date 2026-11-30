import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_profile.dart';
import '../services/firebase_agent_service.dart';

class AgentWithdrawScreen extends StatefulWidget {
  final AgentProfile profile;

  const AgentWithdrawScreen({
    super.key,
    required this.profile,
  });

  @override
  State<AgentWithdrawScreen> createState() => _AgentWithdrawScreenState();
}

class _AgentWithdrawScreenState extends State<AgentWithdrawScreen> {
  static const String _apiBaseUrl = 'https://lidolakay-backend-production.up.railway.app/api';

  final TextEditingController _usernameCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ),
  );

  bool _searching = false;
  bool _submitting = false;
  String? _searchError;
  Map<String, dynamic>? _selectedPlayer;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<String?> _getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('agent_backend_token') ??
        prefs.getString('admin_token') ??
        prefs.getString('agent_auth_token');
  }

  Future<void> _searchPlayer() async {
    final raw = _usernameCtrl.text.trim();
    final cleanHandle = raw.replaceAll('@', '').trim().toLowerCase();
    if (cleanHandle.isEmpty) {
      setState(() => _searchError = 'Antre @username jwè a anvan.');
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
      _selectedPlayer = null;
    });

    try {
      final token = await _getAuthToken();
      Map<String, dynamic>? found;

      if (token != null && token.isNotEmpty) {
        try {
          final res = await _dio.get(
            '/agent/players/search',
            queryParameters: {'username': cleanHandle},
            options: Options(headers: {'Authorization': 'Bearer '}),
          );
          final data = res.data;
          if (data is Map && data['data'] is Map) {
            found = Map<String, dynamic>.from(data['data'] as Map);
          } else if (data is Map && data['player'] is Map) {
            found = Map<String, dynamic>.from(data['player'] as Map);
          }
        } on DioException catch (e) {
          if (e.response?.statusCode != 401 && e.response?.statusCode != 404) {
            rethrow;
          }
        }
      }

      if (found == null) {
        await FirebaseAgentService.instance.ensureInitialized();
        final db = FirebaseFirestore.instance;
        final usersSnap = await db.collection('users').get();
        for (final doc in usersSnap.docs) {
          final d = doc.data();
          final u = (d['username'] ?? '').toString().replaceAll('@', '').trim().toLowerCase();
          if (u == cleanHandle) {
            found = {
              'id': doc.id,
              'username': '@',
              'cleanUsername': u,
              'name': (d['fullName'] ?? d['name'] ?? '@').toString(),
              'photoUrl': (d['avatarUrl'] ?? d['photoUrl'] ?? '').toString(),
            };
            break;
          }
        }
      }

      if (found == null) {
        found = {
          'id': '',
          'username': '@',
          'cleanUsername': cleanHandle,
          'name': '@',
          'photoUrl': '',
        };
      } else {
        final u = (found['username'] ?? cleanHandle).toString().replaceAll('@', '').trim().toLowerCase();
        found['username'] = '@';
        found['cleanUsername'] = u;
        found['name'] = (found['fullName'] ?? found['name'] ?? '@').toString();
        found['photoUrl'] = (found['avatarUrl'] ?? found['photoUrl'] ?? '').toString();
      }

      if (!mounted) return;
      setState(() {
        _searching = false;
        _selectedPlayer = found;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _searchError = 'Erè pandan rechèch jwè a: $e';
      });
    }
  }

  Future<void> _confirmWithdrawFlow() async {
    final player = _selectedPlayer;
    if (player == null) return;

    final rawAmt = _amountCtrl.text.trim().replaceAll(',', '').replaceAll(' ', '');
    final amount = double.tryParse(rawAmt) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Antre yon kantite lajan valid an HTG.')),
      );
      return;
    }

    
    const handle = '@';

    setState(() => _submitting = true);

    String docId = '';
    bool usedBackend = false;
    String? backendTxId;
    final token = await _getAuthToken();

    try {
      if (token != null && token.isNotEmpty) {
        try {
          final res = await _dio.post(
            '/agent/withdrawal/initiate',
            data: {
              'playerIdentifier': handle,
              'amountHtg': amount.round(),
              'idempotencyKey': 'ret-${widget.profile.code}-${DateTime.now().millisecondsSinceEpoch}',
            },
            options: Options(headers: {'Authorization': 'Bearer '}),
          );
          final data = res.data is Map ? res.data['data'] : null;
          backendTxId = data is Map ? (data['transactionId'] ?? '').toString() : null;
          usedBackend = true;
        } on DioException catch (e) {
          if (e.response?.statusCode != 401) {
            rethrow;
          }
        }
      }

      await FirebaseAgentService.instance.ensureInitialized();
      final ref = await FirebaseFirestore.instance.collection('agent_withdrawals').add({
        'agentId': widget.profile.docId,
        'agentCode': widget.profile.code,
        'agentName': widget.profile.name,
        'playerId': (player['id'] ?? '').toString(),
        'playerUsername': handle,
        'playerName': (player['name'] ?? handle).toString(),
        'amount': amount,
        'backendTxId': backendTxId ?? '',
        'usedBackend': usedBackend,
        'status': 'PIN_DEMANDE',
        'createdAt': FieldValue.serverTimestamp(),
      });
      docId = ref.id;
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erè pandan demann retrè a: $e')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _submitting = false);

    await _showWaitingForPlayerPinDialog(
      docId: docId,
      handle: handle,
      amount: amount,
    );
  }

  Future<void> _showWaitingForPlayerPinDialog({
    required String docId,
    required String handle,
    required double amount,
  }) async {
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? sub;
    String statusMessage = "N'ap tann jwè a konfime kòd PIN li!";
    bool confirmed = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            sub ??= FirebaseFirestore.instance
                .collection('agent_withdrawals')
                .doc(docId)
                .snapshots()
                .listen((snap) {
              final data = snap.data();
              if (data == null) return;
              final st = (data['status'] ?? '').toString().toUpperCase();
              if (st == 'KONFIME' || st == 'COMPLETED') {
                confirmed = true;
                if (ctx.mounted) {
                  setDialogState(() {
                    statusMessage = 'Retrè konfime avèk siksè!';
                  });
                }
              } else if (st == 'ANILE' || st == 'CANCELLED' || st == 'REJECTED') {
                if (ctx.mounted) {
                  setDialogState(() {
                    statusMessage = 'Jwè a anile oswa rejte demann retrè a.';
                  });
                }
              }
            });

            return AlertDialog(
              backgroundColor: const Color(0xFF06236B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: Color(0xFFFFD426), width: 2),
              ),
              title: const Text(
                'Konfimasyon PIN Retrè',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFFFD426),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!confirmed)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 14),
                      child: CircularProgressIndicator(
                        color: Color(0xFFFFD426),
                        strokeWidth: 3,
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 52),
                    ),
                  Text(
                    statusMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: confirmed ? const Color(0xFF4ADE80) : Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Jwè:  • Montan: ${amount.toStringAsFixed(0)} HTG',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD426),
                      foregroundColor: const Color(0xFF06236B),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      confirmed ? 'Fèmen' : 'Anile / Fèmen',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    await sub?.cancel();
    if (confirmed && mounted) {
      setState(() {
        _amountCtrl.clear();
        _selectedPlayer = null;
        _usernameCtrl.clear();
      });
    }
  }

  Widget _buildTopBar(BuildContext context, {VoidCallback? onBack}) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF0839A6),
            border: Border.all(color: Colors.white38, width: 1.2),
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            onPressed: onBack ?? () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFFD426), width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/images/app_icon.jpg', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lido Lakay',
                style: TextStyle(
                  color: Color(0xFFFFD426),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  height: 1.05,
                ),
              ),
              Text(
                'Agent',
                style: TextStyle(
                  color: Color(0xFFFFD426),
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF0839A6),
            border: Border.all(color: Colors.white38, width: 1.2),
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            icon: const Icon(Icons.home, color: Colors.white, size: 22),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0B48C9), Color(0xFF05246E)]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFD426), width: 2),
      ),
      child: const Row(
        children: [
          Icon(Icons.account_balance_wallet, color: Color(0xFFFFD426), size: 38),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Retrè',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    height: 1.05,
                  ),
                ),
                Text(
                  'Rete lajan ou san pwoblèm !',
                  style: TextStyle(
                    color: Color(0xFFFFD426),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterTrust() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0B48C9), Color(0xFF05246E)]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF60A5FA), width: 1.5),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Icon(Icons.verified_user, color: Color(0xFFFFD426), size: 24),
                Text('Sekirite\nGaranti', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Icon(Icons.bolt, color: Color(0xFFFFD426), size: 24),
                Text('Retrè\nRapid', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Icon(Icons.headset_mic, color: Colors.white, size: 24),
                Text('Sipò\n24/7', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPlayer = _selectedPlayer != null;
    final playerHandle = (hasPlayer ? _selectedPlayer!['username'] : '').toString();
    final playerName = (hasPlayer ? _selectedPlayer!['name'] : '').toString();
    final avatarUrl = (hasPlayer ? _selectedPlayer!['photoUrl'] : '').toString();

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A6DFF), Color(0xFF06236B), Color(0xFF03123A)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(
                  context,
                  onBack: hasPlayer
                      ? () => setState(() {
                            _selectedPlayer = null;
                            _amountCtrl.clear();
                          })
                      : () => Navigator.of(context).pop(),
                ),
                const SizedBox(height: 12),
                _buildHeroCard(),
                const SizedBox(height: 14),
                if (!hasPlayer) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFF60A5FA), width: 2.2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFFFD426), width: 2.5),
                          ),
                          child: ClipOval(
                            child: Image.asset('assets/images/app_icon.jpg', fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Antre @username jwe an :',
                                style: TextStyle(
                                  color: Color(0xFF06236B),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _usernameCtrl,
                                textInputAction: TextInputAction.search,
                                onSubmitted: (_) => _searching ? null : _searchPlayer(),
                                style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800),
                                decoration: InputDecoration(
                                  hintText: 'Egzanp : @ray',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  filled: true,
                                  fillColor: const Color(0xFFF3F6FB),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _searching ? null : _searchPlayer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B48C9),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                          side: const BorderSide(color: Color(0xFFFFD426), width: 2),
                        ),
                      ),
                      icon: _searching
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.search, size: 24),
                      label: const Text('Chache', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1FF),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info, color: Color(0xFF0A39A8)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _searchError ?? 'Klike sou bouton Chache pou verifye idantite jwè a.',
                            style: TextStyle(
                              color: _searchError != null ? Colors.red.shade800 : const Color(0xFF06236B),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFEAF1FF), Color(0xFFC7D9FA)]),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFFFD426), width: 2.2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFFFD426), width: 2.5),
                          ),
                          child: ClipOval(
                            child: avatarUrl.isNotEmpty
                                ? Image.network(
                                    avatarUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Image.asset('assets/images/app_icon.jpg', fit: BoxFit.cover),
                                  )
                                : Image.asset('assets/images/app_icon.jpg', fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                playerHandle,
                                style: const TextStyle(
                                  color: Color(0xFF06236B),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              Text(
                                playerName,
                                style: const TextStyle(
                                  color: Color(0xFF0A39A8),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFF60A5FA), width: 2.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Antre kantite lajan an :',
                          style: TextStyle(
                            color: Color(0xFF06236B),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6FB),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF93C5FD), width: 1.5),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _amountCtrl,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: const TextStyle(color: Color(0xFF0F172A), fontSize: 16, fontWeight: FontWeight.w800),
                                  decoration: const InputDecoration(
                                    hintText: 'Egzanp : 500, 1000, 2000...',
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                              const Text(
                                'HTG',
                                style: TextStyle(color: Color(0xFF06236B), fontSize: 17, fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _submitting ? null : _confirmWithdrawFlow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B48C9),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                          side: const BorderSide(color: Color(0xFFFFD426), width: 2),
                        ),
                      ),
                      icon: _submitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send, color: Colors.white),
                      label: const Text(
                        'Konfime Retrè a',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _buildFooterTrust(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
