import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../widgets/agent_withdrawal_pin_dialog.dart';

/// Konekte aplikasyon jwè a (mobile_app) sou Socket.IO pou resevwa
/// demann retrè ajan an (`agent:withdrawal_pin_prompt`) epi ouvri
/// pop-up PIN ki montre non ajan an otomatikman.
class AgentSocketListener {
  io.Socket? _socket;

  void connect({
    required String baseUrl,
    required String playerUserId,
    required String playerAuthToken,
    required GlobalKey<NavigatorState> navigatorKey,
    void Function(Map<String, dynamic> resultData)? onWithdrawalCompleted,
  }) {
    disconnect();

    _socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .setAuth({'token': playerAuthToken, 'userId': playerUserId})
          .build(),
    );

    _socket?.onConnect((_) {
      _socket?.emit('join', {'room': 'user:$playerUserId'});
    });

    _socket?.on('agent:withdrawal_pin_prompt', (rawPayload) {
      if (rawPayload is! Map) return;
      final payload = Map<String, dynamic>.from(rawPayload);
      final ctx = navigatorKey.currentContext;
      if (ctx == null) return;

      final txId = (payload['transactionId'] ?? '').toString();
      final agentName = (payload['agentName'] ?? 'Ajan Otorize').toString();
      final amountHtg = int.tryParse((payload['amountHtg'] ?? 0).toString()) ?? 0;
      final feeHtg = int.tryParse((payload['feeHtg'] ?? 0).toString()) ?? 0;
      final expiresAt = DateTime.tryParse((payload['expiresAt'] ?? '').toString()) ??
          DateTime.now().add(const Duration(seconds: 120));

      if (txId.isEmpty || amountHtg <= 0) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final activeCtx = navigatorKey.currentContext;
        if (activeCtx == null) return;

        showDialog<Map<String, dynamic>?>(
          context: activeCtx,
          barrierDismissible: false,
          builder: (_) => AgentWithdrawalPinDialog(
            baseUrl: baseUrl,
            playerAuthToken: playerAuthToken,
            transactionId: txId,
            agentName: agentName,
            amountHtg: amountHtg,
            feeHtg: feeHtg,
            expiresAt: expiresAt,
            onConfirmed: (resData) {
              onWithdrawalCompleted?.call(resData);
              final msg = (resData['playerMessage'] ?? '').toString();
              if (msg.isNotEmpty && navigatorKey.currentContext != null) {
                ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
                  SnackBar(content: Text(msg)),
                );
              }
            },
          ),
        );
      });
    });
  }
  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}
