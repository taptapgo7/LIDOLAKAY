import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class PlayerDepositOtpListener extends StatefulWidget {
  final Widget child;

  const PlayerDepositOtpListener({
    super.key,
    required this.child,
  });

  @override
  State<PlayerDepositOtpListener> createState() => _PlayerDepositOtpListenerState();
}

class _PlayerDepositOtpListenerState extends State<PlayerDepositOtpListener> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _depositSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _withdrawSub;
  String? _activeOtpDocId;
  String? _activePinDocId;
  bool _otpDialogVisible = false;
  bool _pinDialogVisible = false;
  BuildContext? _otpDialogCtx;
  BuildContext? _pinDialogCtx;
  String _lastUsername = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = context.watch<AuthProvider>().user;
    final cleanUsername = (user?.username ?? '').replaceAll('@', '').trim().toLowerCase();
    if (cleanUsername != _lastUsername) {
      _lastUsername = cleanUsername;
      _bindListeners(cleanUsername);
    }
  }

  void _bindListeners(String cleanUsername) {
    _depositSub?.cancel();
    _withdrawSub?.cancel();
    _depositSub = null;
    _withdrawSub = null;
    if (cleanUsername.isEmpty) return;

    final handle = '@';
    try {
      _depositSub = FirebaseFirestore.instance
          .collection('agent_deposits')
          .where('playerUsername', isEqualTo: handle)
          .snapshots()
          .listen((snap) {
        QueryDocumentSnapshot<Map<String, dynamic>>? pendingDoc;
        for (final doc in snap.docs) {
          final status = (doc.data()['status'] ?? '').toString().toUpperCase();
          if (status == 'OTP_DEMANDE' || status == 'PENDING_OTP') {
            pendingDoc = doc;
            break;
          }
        }

        if (pendingDoc != null) {
          final data = pendingDoc.data();
          final code = (data['otpCode'] ?? data['otp'] ?? '').toString().trim();
          final amount = (data['amount'] ?? '').toString();
          final agentName = (data['agentName'] ?? 'Ajan Lido Lakay').toString();

          if (code.isNotEmpty && !_otpDialogVisible && _activeOtpDocId != pendingDoc.id) {
            _activeOtpDocId = pendingDoc.id;
            _showPlayerOtpPopup(otpCode: code, amount: amount, agentName: agentName);
          }
        } else if (_otpDialogVisible) {
          _dismissOtpDialog();
          _activeOtpDocId = null;
        }
      }, onError: (_) {});

      _withdrawSub = FirebaseFirestore.instance
          .collection('agent_withdrawals')
          .where('playerUsername', isEqualTo: handle)
          .snapshots()
          .listen((snap) {
        QueryDocumentSnapshot<Map<String, dynamic>>? pendingPinDoc;
        for (final doc in snap.docs) {
          final status = (doc.data()['status'] ?? '').toString().toUpperCase();
          if (status == 'PIN_DEMANDE' || status == 'PENDING_PIN') {
            pendingPinDoc = doc;
            break;
          }
        }

        if (pendingPinDoc != null) {
          final data = pendingPinDoc.data();
          final amount = (data['amount'] ?? '').toString();
          final agentName = (data['agentName'] ?? 'Ajan Lido Lakay').toString();

          if (!_pinDialogVisible && _activePinDocId != pendingPinDoc.id) {
            _activePinDocId = pendingPinDoc.id;
            _showPlayerPinPopup(
              docId: pendingPinDoc.id,
              amount: amount,
              agentName: agentName,
            );
          }
        } else if (_pinDialogVisible) {
          _dismissPinDialog();
          _activePinDocId = null;
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  void _dismissOtpDialog() {
    if (_otpDialogVisible && _otpDialogCtx != null && Navigator.of(_otpDialogCtx!, rootNavigator: true).canPop()) {
      Navigator.of(_otpDialogCtx!, rootNavigator: true).pop();
    }
    _otpDialogVisible = false;
    _otpDialogCtx = null;
  }

  void _dismissPinDialog() {
    if (_pinDialogVisible && _pinDialogCtx != null && Navigator.of(_pinDialogCtx!, rootNavigator: true).canPop()) {
      Navigator.of(_pinDialogCtx!, rootNavigator: true).pop();
    }
    _pinDialogVisible = false;
    _pinDialogCtx = null;
  }

  Future<void> _showPlayerOtpPopup({
    required String otpCode,
    required String amount,
    required String agentName,
  }) async {
    if (!mounted) return;
    _otpDialogVisible = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        _otpDialogCtx = ctx;
        return AlertDialog(
          backgroundColor: const Color(0xFF06236B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Color(0xFFFFD426), width: 2),
          ),
          title: const Text(
            'Kòd OTP Depo',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFFFD426), fontSize: 21, fontWeight: FontWeight.w900),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                amount.isNotEmpty
                    ? 'Ajan  mande konfimasyon pou depo  HTG.'
                    : 'Ajan  mande konfimasyon depo w.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFD426), width: 2),
                ),
                child: SelectableText(
                  otpCode,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF06236B),
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 8,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: otpCode));
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Kòd OTP a kopye!')));
                }
              },
              icon: const Icon(Icons.copy, color: Color(0xFFFFD426)),
              label: const Text('Kopye', style: TextStyle(color: Color(0xFFFFD426))),
            ),
            ElevatedButton(
              onPressed: _dismissOtpDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD426),
                foregroundColor: const Color(0xFF06236B),
              ),
              child: const Text('Fèmen', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        );
      },
    );

    _otpDialogVisible = false;
    _otpDialogCtx = null;
  }

  Future<void> _showPlayerPinPopup({
    required String docId,
    required String amount,
    required String agentName,
  }) async {
    if (!mounted) return;
    _pinDialogVisible = true;
    final pinCtrl = TextEditingController();
    String? errText;
    bool saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        _pinDialogCtx = dialogCtx;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> confirmPin() async {
              final pin = pinCtrl.text.trim();
              if (pin.length < 4) {
                setDialogState(() => errText = 'Antre kòd PIN ou (omwen 4 chif).');
                return;
              }
              setDialogState(() {
                saving = true;
                errText = null;
              });
              try {
                await FirebaseFirestore.instance.collection('agent_withdrawals').doc(docId).update({
                  'status': 'KONFIME',
                  'confirmedAt': FieldValue.serverTimestamp(),
                });
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                }
              } catch (e) {
                if (ctx.mounted) {
                  setDialogState(() {
                    saving = false;
                    errText = 'Erè konfimasyon PIN: $e';
                  });
                }
              }
            }

            return AlertDialog(
              backgroundColor: const Color(0xFF06236B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: Color(0xFFFFD426), width: 2),
              ),
              title: const Text(
                'Konfime Retrè ak PIN',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFFFD426), fontSize: 20, fontWeight: FontWeight.w900),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ajan  mande w konfime retrè  HTG la.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF06236B), fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 6),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Kòd PIN',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  if (errText != null) ...[
                    const SizedBox(height: 8),
                    Text(errText!, style: const TextStyle(color: Color(0xFFFF6B6B), fontWeight: FontWeight.w800)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Anile', style: TextStyle(color: Colors.white70)),
                ),
                ElevatedButton(
                  onPressed: saving ? null : confirmPin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD426),
                    foregroundColor: const Color(0xFF06236B),
                  ),
                  child: const Text('Valide PIN', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            );
          },
        );
      },
    );

    pinCtrl.dispose();
    _pinDialogVisible = false;
    _pinDialogCtx = null;
  }

  @override
  void dispose() {
    _depositSub?.cancel();
    _withdrawSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}