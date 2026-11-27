import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/game_state_model.dart';

class PlayerHudWidget extends StatelessWidget {
  final PlayerGameModel player;
  final bool isCurrentTurn;
  final int secondsLeft;

  const PlayerHudWidget({
    super.key,
    required this.player,
    required this.isCurrentTurn,
    required this.secondsLeft,
  });

  Color _colorFromKey(String key) {
    switch (key) {
      case 'BLUE':
        return AppTheme.ludoBlue;
      case 'YELLOW':
        return AppTheme.ludoYellow;
      case 'GREEN':
        return AppTheme.ludoGreen;
      default:
        return AppTheme.ludoRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pColor = _colorFromKey(player.color);
    final avatar = AppConstants.resolveMediaUrl(player.avatarUrl);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isCurrentTurn ? pColor.withValues(alpha: 0.25) : AppTheme.cardNavy,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrentTurn ? AppTheme.goldPrimary : pColor.withValues(alpha: 0.6),
          width: isCurrentTurn ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: pColor,
            backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
            child: avatar.isEmpty ? Text(player.username[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)) : null,
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                player.username,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              Text(
                isCurrentTurn ? 'Tou pa l • ${secondsLeft}s' : (player.isConnected ? 'Konekte' : 'Dekonekte...'),
                style: TextStyle(
                  fontSize: 10,
                  color: isCurrentTurn ? AppTheme.goldPrimary : Colors.white60,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}