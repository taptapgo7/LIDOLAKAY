import 'package:flutter/material.dart';
import '../core/network/admin_api_client.dart';
import '../core/network/admin_socket_client.dart';

typedef JsonMap = Map<String, dynamic>;

class AdminSupportProvider extends ChangeNotifier {
  List<JsonMap> _conversations = [];
  List<JsonMap> _currentThread = [];
  String? _selectedUserId;

  List<JsonMap> get conversations => _conversations;
  List<JsonMap> get currentThread => _currentThread;
  String? get selectedUserId => _selectedUserId;

  Future<void> fetchConversations() async {
    try {
      final res = await AdminApiClient().dio.get('/admin/support/conversations');
      final raw = res.data['data'] as List<dynamic>? ?? [];
      _conversations = raw.map((e) => JsonMap.from(e as Map)).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> selectConversation(String userId) async {
    _selectedUserId = userId;
    notifyListeners();
    try {
      final res = await AdminApiClient().dio.get('/admin/support/$userId');
      final raw = res.data['data'] as List<dynamic>? ?? [];
      _currentThread = raw.map((e) => JsonMap.from(e as Map)).toList();
      notifyListeners();
    } catch (_) {}
  }

  void listenLive() {
    final socket = AdminSocketClient().socket;
    if (socket == null) {
      return;
    }
    socket.off('support:message');
    socket.on('support:message', (data) {
      if (data is Map) {
        final msg = JsonMap.from(data);
        fetchConversations();
        if (_selectedUserId != null && msg['roomUserId'] == _selectedUserId) {
          if (!_currentThread.any((m) => m['id'] == msg['id'])) {
            _currentThread.add(msg);
            notifyListeners();
          }
        }
      }
    });
  }

  void sendReply(String content) {
    if (_selectedUserId == null || content.trim().isEmpty) {
      return;
    }
    final socket = AdminSocketClient().socket;
    if (socket != null && socket.connected) {
      socket.emit('support:send', {
        'targetUserId': _selectedUserId,
        'content': content.trim(),
      });
    } else {
      AdminApiClient()
          .dio
          .post('/admin/support/$_selectedUserId', data: {'content': content.trim()})
          .then((_) => selectConversation(_selectedUserId!));
    }
  }
}