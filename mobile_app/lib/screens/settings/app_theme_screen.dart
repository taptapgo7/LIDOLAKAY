import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';

class AppThemeScreen extends StatelessWidget {
  const AppThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.read<AuthProvider>();

    final themes = [
      {'id': 'dark_gold', 'name': 'Ble Wa & Lò (Logo Ofisyèl)', 'desc': 'Tèm nwa ble pwofon ak aksan lò klere', 'color': AppTheme.royalBlue},
      {'id': 'emerald_vip', 'name': 'Vè VIP Kazino', 'desc': 'Anbyans tab jwèt vè pwofesyonèl', 'color': AppTheme.ludoGreen},
      {'id': 'light_royal', 'name': 'Klè Royal (Lajounen)', 'desc': 'Entèfas blan klere pou solèy', 'color': Colors.white},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Tèm Aplikasyon an')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: themes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = themes[index];
          final id = item['id'] as String;
          final selected = settings.appTheme == id;

          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: selected ? AppTheme.goldPrimary : Colors.transparent, width: 2),
            ),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: item['color'] as Color),
              title: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(item['desc'] as String),
              trailing: selected ? const Icon(Icons.check_circle, color: AppTheme.goldPrimary) : null,
              onTap: () async {
                await settings.setAppTheme(id);
                await auth.updatePreferences(appTheme: id);
              },
            ),
          );
        },
      ),
    );
  }
}