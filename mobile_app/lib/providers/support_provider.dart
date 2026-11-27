import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/network/socket_client.dart';
import '../models/support_message_model.dart';

class SupportProvider extends ChangeNotifier {
  List<SupportMessageModel> _messages = [];
  bool _isLoading = false;
  bool _isUploading = false;

  List<SupportMessageModel> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;

  Future<void> loadHistory() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await ApiClient().dio.get('/support/messages');
      _messages = (res.data['data'] as List<dynamic>? ?? [])
          .map((e) => SupportMessageModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  void listenLive() {
    final socket = SocketClient().socket;
    if (socket == null) {
      return;
    }
    socket.off('support:message');
    socket.on('support:message', (data) {
      if (data is Map) {
        final msg = SupportMessageModel.fromJson(Map<String, dynamic>.from(data));
        if (!_messages.any((m) => m.id == msg.id)) {
          _messages.add(msg);
          notifyListeners();
        }
      }
    });
  }

  void sendMessage(String content) {
    if (content.trim().isEmpty) {
      return;
    }
    final socket = SocketClient().socket;
    if (socket != null && socket.connected) {
      socket.emit('support:send', {'content': content.trim()});
    } else {
      ApiClient().dio.post('/support/messages', data: {'content': content.trim()}).then((_) => loadHistory());
    }
  }

  Future<String?> sendAttachment(File file, {String? caption}) async {
    if (_isUploading) return null;
    _isUploading = true;
    notifyListeners();
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: file.uri.pathSegments.last),
        if (caption != null && caption.trim().isNotEmpty) 'content': caption.trim(),
      });
      final res = await ApiClient().dio.post('/support/messages/attachment', data: formData);
      final data = res.data['data'];
      if (data is Map) {
        final msg = SupportMessageModel.fromJson(Map<String, dynamic>.from(data));
        if (!_messages.any((m) => m.id == msg.id)) {
          _messages.add(msg);
        }
      } else {
        await loadHistory();
      }
      _isUploading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isUploading = false;
      notifyListeners();
      return ApiClient.extractError(e);
    }
  }
}