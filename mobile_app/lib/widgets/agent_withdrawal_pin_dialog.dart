import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Pop-up PIN retrè sou aplikasyon jwè a (mobile_app).
/// Ekzanp mesaj: "Ou deside retire 5,000 HTG kay [Non Ajan]. Antre kòd PIN ou pou konfime."
class AgentWithdrawalPinDialog extends StatefulWidget {
  final String baseUrl;
  final String playerAuthToken;
  final String transactionId;
  final String agentName;
  final int amountHtg;
  final int feeHtg;
  final DateTime expiresAt;
  final void Function(Map<String, dynamic> resultData)? onConfirmed;

  const AgentWithdrawalPinDialog({
    super.key,
    required this.baseUrl,
    required this.playerAuthToken,
    required this.transactionId,
    required this.agentName,
    required this.amountHtg,
    required this.feeHtg,
    required this.expiresAt,
    this.onConfirmed,
  });

  @override
  State<AgentWithdrawalPinDialog> createState() => _AgentWithdrawalPinDialogState();
}

class _AgentWithdrawalPinDialogState extends State<AgentWithdrawalPinDialog> {
  final _pinCtrl = TextEditingController();
  bool _submitting = false;
  String? _errorText;
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final diff = widget.expiresAt.difference(DateTime.now()).inSeconds;
    if (diff <= 0) {
      _timer?.cancel();
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      return;
    }
    if (mounted) setState(() => _secondsLeft = diff);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitPin() async {
    final pin = _pinCtrl.text.trim();
    if (pin.length < 4) {
      setState(() => _errorText = 'Antre kòd PIN sekirite aplikasyon w lan.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final res = await http.post(
        Uri.parse('${widget.baseUrl}/api/agent/withdrawal/confirm-pin'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.playerAuthToken}',
        },
        body: jsonEncode({
          'transactionId': widget.transactionId,
          'pin': pin,
        }),
      );

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200 || body['success'] != true) {
        setState(() {
          _errorText = (body['message'] ?? 'PIN lan pa bon.').toString();
        });
        return;
      }

      final data = (body['data'] ?? {}) as Map<String, dynamic>;
      widget.onConfirmed?.call(data);
      if (mounted) Navigator.of(context).pop(data);
    } catch (e) {
      setState(() => _errorText = 'Erè rezo: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalDebit = widget.amountHtg + widget.feeHtg;
    final promptText =
        'Ou deside retire ${widget.amountHtg} HTG kay ${widget.agentName}. Antre kòd PIN ou pou konfime.';

    return AlertDialog(
      title: Text('Konfimasyon Retrè ($_secondsLeft s)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(promptText, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            'Montan: ${widget.amountHtg} HTG • Frè: ${widget.feeHtg} HTG • Total debi: $totalDebit HTG',
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 6,
            decoration: InputDecoration(
              labelText: 'Kòd PIN Sekirite',
              errorText: _errorText,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Anile'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submitPin,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Konfime'),
        ),
      ],
    );
  }
}