import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_profile.dart';
import '../services/firebase_agent_service.dart';

class AgentDepositAmountScreen extends StatefulWidget {
  final AgentProfile profile;
  final Map<String, dynamic> player;

  const AgentDepositAmountScreen({
    super.key,
    required this.profile,
    required this.player,
  });

  @override
  State<AgentDepositAmountScreen> createState() => _AgentDepositAmountScreenState();
}

class _AgentDepositAmountScreenState extends State<AgentDepositAmountScreen> {
  static const String _apiBaseUrl = 'https://lidolakay-backend-production.up.railway.app/api';

  final TextEditingController _amountCtrl = TextEditingController();
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ),
  );

  bool _sendingOtp = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<String?> _getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('agent_backend_token') ??
        prefs.getString('admin_token') ??
        prefs.getString('agent_auth_token');
  }

  String _generateSixDigitOtp() {
    final code = (DateTime.now().microsecondsSinceEpoch % 900000) + 100000;
    return code.toString();
  }

  Future<String> _createFirestoreDepositRequest({
    required double amount,
    required String handle,
    required String uName,
  }) async {
    await FirebaseAgentService.instance.ensureInitialized();
    final db = FirebaseFirestore.instance;
    final docRef = await db.collection('agent_deposits').add({
      'agentId': widget.profile.docId,
      'agentCode': widget.profile.code,
      'agentName': widget.profile.name,
      'playerId': (widget.player['id'] ?? '').toString(),
      'playerUsername': handle,
      'playerName': (widget.player['name'] ?? uName).toString(),
      'amount': amount,
      'otpCode': _generateSixDigitOtp(),
      'status': 'OTP_DEMANDE',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Future<void> _showOtpPopupDialog({
    required double amount,
    required String handle,
    required String uName,
    required String txId,
    required String? token,
    required bool usedBackend,
  }) async {
    final otpCtrl = TextEditingController();
    String? popupError;
    bool verifying = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> submitOtp() async {
              final code = otpCtrl.text.trim();
              if (code.isEmpty) {
                setDialogState(() => popupError = 'Antre kòd OTP jwè a bay la.');
                return;
              }

              setDialogState(() {
                verifying = true;
                popupError = null;
              });

              try {
                if (usedBackend && token != null && token.isNotEmpty) {
                  await _dio.post(
                    '/agent/deposit/confirm',
                    data: {
                      if (txId.isNotEmpty) 'transactionId': txId,
                      'playerIdentifier': handle,
                      'amountHtg': amount.round(),
                      'otpCode': code,
                    },
                    options: Options(headers: {'Authorization': 'Bearer '}),
                  );
                } else {
                  await FirebaseAgentService.instance.ensureInitialized();
                  final db = FirebaseFirestore.instance;
                  if (txId.isNotEmpty) {
                    await db.collection('agent_deposits').doc(txId).update({
                      'otpCode': code,
                      'status': 'KONFIME',
                      'confirmedAt': FieldValue.serverTimestamp(),
                    });
                  }
                }

                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();

                if (!mounted) return;
                _amountCtrl.clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Depo ${amount.toStringAsFixed(0)} HTG pou  konfime avèk siksè!',
                    ),
                  ),
                );
              } on DioException catch (dioErr) {
                final data = dioErr.response?.data;
                final msg = data is Map ? (data['message'] ?? '').toString().trim() : '';
                setDialogState(() {
                  verifying = false;
                  popupError = msg.isNotEmpty
                      ? msg
                      : 'Kòd OTP a pa bon oswa li ekspire. Eseye ankò.';
                });
              } catch (e) {
                setDialogState(() {
                  verifying = false;
                  popupError = 'Erè pandan konfimasyon OTP a: $e';
                });
              }
            }

            return AlertDialog(
              backgroundColor: const Color(0xFF06236B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: Color(0xFFFFD426), width: 2),
              ),
              title: const Text(
                'Konfimasyon OTP',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFFFD426),
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Mande  kòd OTP li resevwa a pou depo ${amount.toStringAsFixed(0)} HTG la.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF60A5FA), width: 1.8),
                    ),
                    child: TextField(
                      controller: otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF06236B),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 6,
                      ),
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'Antre OTP',
                        hintStyle: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => verifying ? null : submitOtp(),
                    ),
                  ),
                  if (popupError != null && popupError!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      popupError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFF6B6B),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: verifying ? null : () => Navigator.of(ctx).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Anile',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: verifying ? null : submitOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD426),
                          foregroundColor: const Color(0xFF06236B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: verifying
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Color(0xFF06236B),
                                ),
                              )
                            : const Text(
                                'Valide',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );

    otpCtrl.dispose();
  }

  Future<void> _sendOtpDeposit() async {
    final rawAmt = _amountCtrl.text.trim().replaceAll(',', '').replaceAll(' ', '');
    final amount = double.tryParse(rawAmt) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Antre yon kantite lajan valid an HTG.')),
      );
      return;
    }

    final uName = (widget.player['cleanUsername'] ?? widget.player['username'] ?? '')
        .toString()
        .replaceAll('@', '')
        .trim();
    final handle = uName.startsWith('@') ? uName : '@';

    setState(() => _sendingOtp = true);
    try {
      final token = await _getAuthToken();
      String txId = '';
      bool usedBackend = false;

      if (token != null && token.isNotEmpty) {
        try {
          final res = await _dio.post(
            '/agent/deposit/initiate',
            data: {
              'playerIdentifier': handle,
              'amountHtg': amount.round(),
              'idempotencyKey': 'dep-${widget.profile.code}-${DateTime.now().millisecondsSinceEpoch}',
            },
            options: Options(headers: {'Authorization': 'Bearer '}),
          );
          final data = res.data is Map ? res.data['data'] : null;
          txId = data is Map ? (data['transactionId'] ?? '').toString() : '';
          usedBackend = true;
        } on DioException catch (dioErr) {
          if (dioErr.response?.statusCode != 401) {
            rethrow;
          }
        }
      }

      if (!usedBackend) {
        txId = await _createFirestoreDepositRequest(
          amount: amount,
          handle: handle,
          uName: uName,
        );
      }

      if (!mounted) return;
      setState(() => _sendingOtp = false);

      await _showOtpPopupDialog(
        amount: amount,
        handle: handle,
        uName: uName,
        txId: txId,
        token: token,
        usedBackend: usedBackend,
      );
    } on DioException catch (dioErr) {
      if (!mounted) return;
      final serverMsg = dioErr.response?.data is Map
          ? (dioErr.response?.data['message'] ?? '').toString()
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            serverMsg.isNotEmpty
                ? 'Erè pandan voye OTP a: '
                : 'Erè rezo pandan voye OTP a (kòd ${dioErr.response?.statusCode ?? "N/A"}).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erè pandan voye OTP a: $e')),
      );
    } finally {
      if (mounted && _sendingOtp) {
        setState(() => _sendingOtp = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleanHandle = (widget.player['cleanUsername'] ?? widget.player['username'] ?? 'jwè')
        .toString()
        .replaceAll('@', '')
        .trim();
    final handle = '@$cleanHandle';
    final playerFullName = (widget.player['name'] ?? '').toString().trim();
    final avatarUrl = (widget.player['photoUrl'] ?? widget.player['avatarUrl'] ?? '').toString().trim();

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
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
                                  onPressed: () => Navigator.of(context).pop(),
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
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFFFFE047), Color(0xFFF5A600)],
                                      ),
                                      border: Border.all(color: const Color(0xFFFFD426), width: 3),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.4),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(2.5),
                                      child: ClipOval(
                                        child: avatarUrl.isNotEmpty
                                            ? Image.network(
                                                avatarUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => Image.asset(
                                                  'assets/images/app_icon.jpg',
                                                  fit: BoxFit.cover,
                                                ),
                                              )
                                            : Image.asset('assets/images/app_icon.jpg', fit: BoxFit.cover),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: 0,
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2563EB),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: const Icon(Icons.check, color: Colors.white, size: 14),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFEAF1FF), Color(0xFFC7D9FA)],
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: const Color(0xFFFFD426), width: 2.2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        handle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF06236B),
                                          fontSize: 19,
                                          fontWeight: FontWeight.w900,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        playerFullName.isNotEmpty ? playerFullName : 'Jwè Lido Lakay',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0B48C9), Color(0xFF05246E)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: const Color(0xFF60A5FA), width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 66,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: const Color(0xFFFFD426), width: 1.5),
                                  ),
                                  child: const Icon(
                                    Icons.account_balance_wallet,
                                    color: Color(0xFFFFD426),
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        'Depo Kont ou',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 23,
                                          fontWeight: FontWeight.w900,
                                          fontStyle: FontStyle.italic,
                                          height: 1.08,
                                        ),
                                      ),
                                      Text(
                                        'Ak Lido Lakay',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFFFFD426),
                                          fontSize: 21,
                                          fontWeight: FontWeight.w900,
                                          fontStyle: FontStyle.italic,
                                          height: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: const Color(0xFF60A5FA), width: 2.2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: Color(0xFF0A39A8),
                                      child: Icon(Icons.attach_money, color: Colors.white, size: 22),
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Antre kantite lajan an :',
                                        style: TextStyle(
                                          color: Color(0xFF06236B),
                                          fontSize: 17.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  height: 50,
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
                                          style: const TextStyle(
                                            color: Color(0xFF0F172A),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText: 'Egzanp : 500, 1000, 2000...',
                                            hintStyle: TextStyle(
                                              color: Color(0xFF64748B),
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            border: InputBorder.none,
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'HTG',
                                        style: TextStyle(
                                          color: Color(0xFF06236B),
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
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
                            height: 58,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFFFE45E), Color(0xFFF59E0B)],
                              ),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: const Color(0xFFFEF08A), width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.42),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(30),
                                onTap: _sendingOtp ? null : _sendOtpDeposit,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF0A39A8),
                                          shape: BoxShape.circle,
                                        ),
                                        child: _sendingOtp
                                            ? const Padding(
                                                padding: EdgeInsets.all(10),
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Icon(Icons.lock, color: Colors.white, size: 22),
                                      ),
                                      const Expanded(
                                        child: Text(
                                          'Voye OTP',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Color(0xFF06236B),
                                            fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.only(right: 6),
                                        child: Icon(
                                          Icons.keyboard_double_arrow_right,
                                          color: Color(0xFF06236B),
                                          size: 28,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0B48C9), Color(0xFF05246E)],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: const Color(0xFF60A5FA), width: 1.5),
                            ),
                            child: const Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      Icon(Icons.bolt, color: Color(0xFFFFD426), size: 26),
                                      Text(
                                        'Transaksyon\nRapid',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          height: 1.15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 40, child: VerticalDivider(color: Colors.white30)),
                                Expanded(
                                  child: Column(
                                    children: [
                                      Icon(Icons.verified_user, color: Color(0xFFFFD426), size: 26),
                                      Text(
                                        'Sekirite\nGaranti',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          height: 1.15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 40, child: VerticalDivider(color: Colors.white30)),
                                Expanded(
                                  child: Column(
                                    children: [
                                      Icon(Icons.headset_mic, color: Colors.white, size: 26),
                                      Text(
                                        'Sipò\n24/7',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          height: 1.15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFACC15), Color(0xFFEAB308)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Lido Lakay... ',
                                    style: TextStyle(
                                      color: Color(0xFF06236B),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  Text(
                                    'Pi pre w toujou !',
                                    style: TextStyle(
                                      color: Color(0xFF0F172A),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}