import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/network/socket_client.dart';
import '../models/game_state_model.dart';

typedef JsonMap = Map<String, dynamic>;

class GameProvider extends ChangeNotifier {
  List<JsonMap> _openMatches = [];
  GameStateModel? _activeGame;
  bool _isLoading = false;
  String? _error;

  List<JsonMap> get openMatches => _openMatches;
  GameStateModel? get activeGame => _activeGame;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchOpenMatches() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiClient().dio.get('/matches/open');
      final raw = res.data['data'] as List<dynamic>? ?? [];
      _openMatches = raw.map((e) => JsonMap.from(e as Map)).toList();
    } catch (e) {
      _error = ApiClient.extractError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<String?> createMatch(int maxPlayers, double betAmount) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiClient().dio.post('/matches/create', data: {
        'maxPlayers': maxPlayers,
        'betAmount': betAmount,
      });
      final roomCode = res.data['data']['roomCode'].toString();
      _isLoading = false;
      notifyListeners();
      return roomCode;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> joinMatch(String roomCode) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiClient().dio.post('/matches/join/$roomCode');
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void bindRoomSocket(String roomCode) {
    final socket = SocketClient().socket;
    if (socket == null) {
      return;
    }

    void emitJoin() {
      socket.emit('match:join', {'roomCode': roomCode});
    }

    socket.off('game:state');
    socket.on('game:state', (data) {
      if (data is JsonMap) {
        _activeGame = GameStateModel.fromJson(data);
        notifyListeners();
      } else if (data is Map) {
        _activeGame = GameStateModel.fromJson(JsonMap.from(data));
        notifyListeners();
      }
    });

    socket.off('connect');
    socket.on('connect', (_) => emitJoin());

    if (socket.connected) {
      emitJoin();
    } else {
      socket.connect();
    }
  }

  void sendPawnMove(String roomCode, int pawnId, {int? dieValue}) {
    final socket = SocketClient().socket;
    if (socket == null) {
      return;
    }
    socket.emit('match:move', {
      'roomCode': roomCode,
      'pawnId': pawnId,
      if (dieValue != null) 'dieValue': dieValue,
    });
  }

  void clearActiveGame() {
    SocketClient().socket?.off('game:state');
    _activeGame = null;
    notifyListeners();
  }

  void rollDice(String roomCode) {
    final socket = SocketClient().socket;
    socket?.emit('match:roll', {'roomCode': roomCode});
  }
}