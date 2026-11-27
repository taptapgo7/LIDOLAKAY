class PawnStateModel {
  final int id;
  final int position;

  PawnStateModel({required this.id, required this.position});

  factory PawnStateModel.fromJson(Map<String, dynamic> json) {
    return PawnStateModel(
      id: json['id'] as int? ?? 0,
      position: json['position'] as int? ?? -1,
    );
  }
}

class PlayerGameModel {
  final String userId;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final String color;
  final int seatIndex;
  final List<PawnStateModel> pawns;
  final int strikes;
  final bool isConnected;

  PlayerGameModel({
    required this.userId,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    required this.color,
    required this.seatIndex,
    required this.pawns,
    required this.strikes,
    required this.isConnected,
  });

  factory PlayerGameModel.fromJson(Map<String, dynamic> json) {
    final rawPawns = (json['pawns'] as List<dynamic>? ?? []);
    return PlayerGameModel(
      userId: json['userId']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      avatarUrl: json['avatarUrl']?.toString(),
      color: json['color']?.toString() ?? 'RED',
      seatIndex: json['seatIndex'] as int? ?? 0,
      pawns: rawPawns.map((e) => PawnStateModel.fromJson(e as Map<String, dynamic>)).toList(),
      strikes: json['strikes'] as int? ?? 0,
      isConnected: json['isConnected'] as bool? ?? true,
    );
  }
}

class LegalMoveModel {
  final int pawnId;
  final int dieValue;
  final int fromPosition;
  final int toPosition;
  final bool isCapture;
  final bool isExitBase;
  final bool isGoal;

  LegalMoveModel({
    required this.pawnId,
    required this.dieValue,
    required this.fromPosition,
    required this.toPosition,
    required this.isCapture,
    required this.isExitBase,
    required this.isGoal,
  });

  factory LegalMoveModel.fromJson(Map<String, dynamic> json) {
    return LegalMoveModel(
      pawnId: json['pawnId'] as int? ?? 0,
      dieValue: json['dieValue'] as int? ?? 0,
      fromPosition: json['fromPosition'] as int? ?? -1,
      toPosition: json['toPosition'] as int? ?? 0,
      isCapture: json['isCapture'] as bool? ?? false,
      isExitBase: json['isExitBase'] as bool? ?? false,
      isGoal: json['isGoal'] as bool? ?? false,
    );
  }
}

class GameStateModel {
  final String matchId;
  final String roomCode;
  final int maxPlayers;
  final double betAmount;
  final double totalPot;
  final double winnerPayout;
  final String status;
  final List<PlayerGameModel> players;
  final String? currentTurnUserId;
  final List<int> dice;
  final List<int> remainingDice;
  final List<LegalMoveModel> legalMoves;
  final int turnDeadline;
  final String? winnerId;
  final String lastEventMessage;

  GameStateModel({
    required this.matchId,
    required this.roomCode,
    required this.maxPlayers,
    required this.betAmount,
    required this.totalPot,
    required this.winnerPayout,
    required this.status,
    required this.players,
    this.currentTurnUserId,
    required this.dice,
    required this.remainingDice,
    required this.legalMoves,
    required this.turnDeadline,
    this.winnerId,
    required this.lastEventMessage,
  });

  factory GameStateModel.fromJson(Map<String, dynamic> json) {
    return GameStateModel(
      matchId: json['matchId']?.toString() ?? '',
      roomCode: json['roomCode']?.toString() ?? '',
      maxPlayers: json['maxPlayers'] as int? ?? 2,
      betAmount: double.tryParse(json['betAmount']?.toString() ?? '0') ?? 0.0,
      totalPot: double.tryParse(json['totalPot']?.toString() ?? '0') ?? 0.0,
      winnerPayout: double.tryParse(json['winnerPayout']?.toString() ?? '0') ?? 0.0,
      status: json['status']?.toString() ?? 'WAITING',
      players: (json['players'] as List<dynamic>? ?? [])
          .map((e) => PlayerGameModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      currentTurnUserId: json['currentTurnUserId']?.toString(),
      dice: (json['dice'] as List<dynamic>? ?? [0, 0]).map((e) => e as int).toList(),
      remainingDice: (json['remainingDice'] as List<dynamic>? ?? []).map((e) => e as int).toList(),
      legalMoves: (json['legalMoves'] as List<dynamic>? ?? [])
          .map((e) => LegalMoveModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      turnDeadline: json['turnDeadline'] as int? ?? 0,
      winnerId: json['winnerId']?.toString(),
      lastEventMessage: json['lastEventMessage']?.toString() ?? '',
    );
  }
}