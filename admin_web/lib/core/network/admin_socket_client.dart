import 'package:socket_io_client/socket_io_client.dart' as io;
import '../constants/admin_constants.dart';

class AdminSocketClient {
  static final AdminSocketClient _instance = AdminSocketClient._internal();
  factory AdminSocketClient() => _instance;
  AdminSocketClient._internal();

  io.Socket? _socket;
  io.Socket? get socket => _socket;

  void connect(String token) {
    if (_socket != null && _socket!.connected) {
      return;
    }
    _socket = io.io(
      AdminConstants.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );
    _socket!.connect();
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}