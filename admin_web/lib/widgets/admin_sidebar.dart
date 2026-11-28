import 'package:flutter/material.dart';
import '../core/theme/admin_theme.dart';

class AdminSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  const AdminSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': Icons.dashboard_rounded, 'label': 'Apèsi & Revni'},
      {'icon': Icons.south_west_rounded, 'label': 'Depo Otomatik'},
      {'icon': Icons.north_east_rounded, 'label': 'Retrè Otomatik'},
      {'icon': Icons.verified_user_rounded, 'label': 'Verifikasyon KYC (18+)'},
      {'icon': Icons.people_alt_rounded, 'label': 'Jesyon Jwè yo'},
      {'icon': Icons.casino_rounded, 'label': 'Pati Lido & Istorik'},
      {'icon': Icons.support_agent_rounded, 'label': 'Chat Live Sèvis Kliyan'},
      {'icon': Icons.celebration_rounded, 'label': 'Evènman & Podyòm'},
      {'icon': Icons.emoji_events_rounded, 'label': 'Chanpyona & Poul'},
      {'icon': Icons.card_giftcard_rounded, 'label': 'Bonis & Kominote'},
      {'icon': Icons.meeting_room_rounded, 'label': 'Kabin'},
      {'icon': Icons.badge_rounded, 'label': 'Ajan Otorize'},
    ];

    return Container(
      width: 260,
      color: AdminTheme.sidebarNavy,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.white12)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/app_icon.jpg',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.casino, color: AdminTheme.goldPrimary, size: 34),
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LIDO LAKAY',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AdminTheme.goldPrimary),
                    ),
                    Text('Panèl Administratè', style: TextStyle(fontSize: 12, color: Colors.white60)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final active = selectedIndex == index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: active ? AdminTheme.goldPrimary.withValues(alpha: 0.16) : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: active ? AdminTheme.goldPrimary : Colors.transparent),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: Icon(
                        item['icon'] as IconData,
                        color: active ? AdminTheme.goldPrimary : Colors.white70,
                      ),
                      title: Text(
                        item['label'] as String,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: active ? FontWeight.bold : FontWeight.normal,
                          color: active ? AdminTheme.goldPrimary : Colors.white,
                        ),
                      ),
                      onTap: () => onSelect(index),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminTheme.ludoRed,
                  side: const BorderSide(color: AdminTheme.ludoRed),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: onLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Dekonekte'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}