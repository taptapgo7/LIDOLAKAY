import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/board_coordinates.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/board_themes.dart';
import '../../models/game_state_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/dice_cup_widget.dart';
import '../../widgets/ludo_board_painter.dart';
import '../../widgets/pawn_widget.dart';
import '../../widgets/player_hud_widget.dart';

class LudoBoardScreen extends StatefulWidget {
  final String roomCode;

  const LudoBoardScreen({super.key, required this.roomCode});

  @override
  State<LudoBoardScreen> createState() => _LudoBoardScreenState();
}

class _LudoBoardScreenState extends State<LudoBoardScreen> {
  Timer? _clockTimer;
  int _secondsLeft = 15;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GameProvider>().bindRoomSocket(widget.roomCode);
    });
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final game = context.read<GameProvider>().activeGame;
      if (game != null && game.turnDeadline > 0 && mounted) {
        final diff = ((game.turnDeadline - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
        setState(() => _secondsLeft = diff.clamp(0, 15));
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Color _pawnColor(String colorKey, BoardThemeConfig theme) {
    switch (colorKey) {
      case 'BLUE':
        return theme.blueColor;
      case 'YELLOW':
        return theme.yellowColor;
      case 'GREEN':
        return theme.greenColor;
      default:
        return theme.redColor;
    }
  }


  @override
  Widget build(BuildContext context) {
    final gp = context.watch<GameProvider>();
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();
    final boardTheme = BoardThemes.byId(settings.boardTheme);
    final game = gp.activeGame;
    final myUserId = auth.user?.id ?? '';

    if (game == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Sal #${widget.roomCode}')),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary)),
      );
    }

    final isMyTurn = game.currentTurnUserId == myUserId;
    PlayerGameModel? activePlayer;
    for (final p in game.players) {
      if (p.userId == game.currentTurnUserId) {
        activePlayer = p;
        break;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFF03175E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF041957),
        title: Text(
          'Sal #${widget.roomCode}',
          style: const TextStyle(color: Color(0xFFFFD11A), fontWeight: FontWeight.w900),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                '${_secondsLeft}s',
                style: TextStyle(
                  color: isMyTurn ? const Color(0xFF1DB954) : const Color(0xFFFFE047),
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Règ Jwèt la',
            onPressed: () => showGameRulesDialog(context),
            icon: const Icon(Icons.menu_book_rounded, color: Color(0xFFFFD11A)),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (activePlayer != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: PlayerHudWidget(
                  player: activePlayer,
                  isCurrentTurn: isMyTurn,
                  secondsLeft: _secondsLeft,
                ),
              ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.maxWidth;
                      final cell = size / 15;
                      return Stack(
                        children: [
                          CustomPaint(
                            size: Size(size, size),
                            painter: LudoBoardPainter(theme: boardTheme),
                          ),
                          ..._buildPawns(game, boardTheme, cell),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DiceCupWidget(
                    dice: game.dice,
                    remainingDice: game.remainingDice,
                    isMyTurn: isMyTurn,
                  ),
                  if (isMyTurn && game.remainingDice.isEmpty) ...[
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC815),
                        foregroundColor: const Color(0xFF061E63),
                      ),
                      onPressed: () => context.read<GameProvider>().rollDice(widget.roomCode),
                      icon: const Icon(Icons.casino_rounded),
                      label: const Text('Lanse De', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Offset _pawnOffset(String color, int position, int pawnIdx, double cell) {
    if (position < 0) {
      final base = BoardCoordinates.baseSpots[color] ?? BoardCoordinates.baseSpots['RED']!;
      final spot = base[pawnIdx % base.length];
      return Offset(spot.dx * cell, spot.dy * cell);
    }
    final stretch = BoardCoordinates.homeStretch[color] ?? BoardCoordinates.homeStretch['RED']!;
    if (position >= 52) {
      final sIdx = (position - 52).clamp(0, stretch.length - 1);
      final spot = stretch[sIdx];
      return Offset(spot.dx * cell, spot.dy * cell);
    }
    final start = BoardCoordinates.colorStartOffset[color] ?? 0;
    final trackIdx = (start + position) % BoardCoordinates.globalTrack.length;
    final spot = BoardCoordinates.globalTrack[trackIdx];
    return Offset(spot.dx * cell, spot.dy * cell);
  }

  List<Widget> _buildPawns(GameStateModel game, BoardThemeConfig theme, double cell) {
    final widgets = <Widget>[];
    final isMyTurn = game.currentTurnUserId == (context.read<AuthProvider>().user?.id ?? '');
    for (final p in game.players) {
      final color = _pawnColor(p.color, theme);
      final canSelectMine = isMyTurn && p.userId == (context.read<AuthProvider>().user?.id ?? '') && game.remainingDice.isNotEmpty;
      for (int i = 0; i < p.pawns.length; i++) {
        final pawn = p.pawns[i];
        final offset = _pawnOffset(p.color, pawn.position, i, cell);
        widgets.add(
          Positioned(
            left: offset.dx,
            top: offset.dy,
            width: cell,
            height: cell,
            child: PawnWidget(
              color: color,
              size: cell * 0.85,
              isSelectable: canSelectMine,
              onTap: canSelectMine
                  ? () => context.read<GameProvider>().sendPawnMove(widget.roomCode, pawn.id, dieValue: game.remainingDice.first)
                  : null,
            ),
          ),
        );
      }
    }
    return widgets;
  }


  void showGameRulesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF041957),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFFFD11A), width: 2),
        ),
        title: const Text(
          'Règ & Prensip Jwèt Lido Lakay',
          style: TextStyle(color: Color(0xFFFFD11A), fontWeight: FontWeight.w900),
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('1. Sòti pyon:', style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.bold)),
              Text('Jwè a bezwen yon 6 sou de a pou l fè yon pyon sòti nan baz la.', style: TextStyle(color: Colors.white, fontSize: 13)),
              SizedBox(height: 8),
              Text('2. Manje pyon advèsè:', style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.bold)),
              Text('Si pyon ou ateri sou menm kaz ak yon pyon advèsè (deyò kaz sekirite/zetwal), li voye pyon advèsè a tounen nan baz la.', style: TextStyle(color: Colors.white, fontSize: 13)),
              SizedBox(height: 8),
              Text('3. Kaz sekirite & rive nan kay:', style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.bold)),
              Text('Kaz sekirite yo pwoteje pyon yo. Premye jwè ki fè tout 4 pyon l antre nan sant/kay la genyen pati a.', style: TextStyle(color: Colors.white, fontSize: 13)),
              SizedBox(height: 8),
              Text('4. Tan chak tou & fair-play:', style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.bold)),
              Text('Jwe nan tou pa w la avan tan an fini. Pa gen okenn triche oswa manipilasyon sou tablo a.', style: TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mwen Konprann', style: TextStyle(color: Color(0xFFFFC815), fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}