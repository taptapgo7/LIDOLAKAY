import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class LockedProfileInfoCard extends StatelessWidget {
  final String fullName;
  final String username;
  final String phone;
  final String email;
  final String city;
  final int level;
  final int xp;

  const LockedProfileInfoCard({
    super.key,
    required this.fullName,
    required this.username,
    required this.phone,
    required this.email,
    required this.city,
    this.level = 1,
    this.xp = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.royalBlue.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Enfòmasyon Idantite (Verouye)', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.goldPrimary)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.goldPrimary, borderRadius: BorderRadius.circular(12)),
                child: Text('Nivo $level • $xp XP', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12)),
              ),
            ],
          ),
          const Divider(height: 20, color: Colors.white24),
          _lockedRow(Icons.person, 'Non Konplè', fullName),
          _lockedRow(Icons.alternate_email, 'Pseudo', '@$username'),
          _lockedRow(Icons.phone_android, 'Telefòn', phone),
          _lockedRow(Icons.email_outlined, 'Imèl', email.isEmpty ? 'Non defini' : email),
          _lockedRow(Icons.location_city, 'Vil', city),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, size: 18, color: AppTheme.goldPrimary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pou sekirite kont ou, enfòmasyon sa yo bloke apre enskripsyon. Kontakte administrasyon Lido Lakay si w bezwen fè yon koreksyon.',
                    style: TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _lockedRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 17, color: Colors.white60),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(color: Colors.white60, fontSize: 13)),
          Expanded(
            child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.lock, size: 14, color: Colors.white38),
        ],
      ),
    );
  }
}