import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class DiceCupWidget extends StatelessWidget {
  final List<int> dice;
  final List<int> remainingDice;
  final bool isMyTurn;

  const DiceCupWidget({
    super.key,
    required this.dice,
    required this.remainingDice,
    required this.isMyTurn,
  });

  @override
  Widget build(BuildContext context) {
    final d1 = dice.isNotEmpty ? dice[0] : 0;
    final d2 = dice.length > 1 ? dice[1] : 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardNavy,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMyTurn ? AppTheme.goldPrimary : Colors.white24,
          width: isMyTurn ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSingleDie(d1, remainingDice.contains(d1)),
          const SizedBox(width: 14),
          _buildSingleDie(d2, _isSecondDieRemaining(d1, d2)),
        ],
      ),
    );
  }

  bool _isSecondDieRemaining(int d1, int d2) {
    if (d1 == d2) {
      return remainingDice.length >= 2;
    }
    return remainingDice.contains(d2);
  }

  Widget _buildSingleDie(int value, bool isActive) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: value == 0 ? 0.3 : (isActive ? 1.0 : 0.35),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? AppTheme.goldPrimary : Colors.grey, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Center(
          child: Text(
            value == 0 ? '-' : '$value',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: value == 6 ? AppTheme.ludoRed : AppTheme.deepNavy,
            ),
          ),
        ),
      ),
    );
  }
}