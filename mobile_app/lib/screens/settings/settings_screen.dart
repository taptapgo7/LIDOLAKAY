import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../auth/phone_check_screen.dart';
import '../legal/privacy_policy_screen.dart';
import '../legal/terms_conditions_screen.dart';
import '../profile/board_theme_screen.dart';
import '../profile/edit_profile_screen.dart';
import '../profile/kyc_verification_screen.dart';
import '../referral/share_friends_screen.dart';
import '../support/help_center_screen.dart';
import 'app_theme_screen.dart';
import 'delete_account_screen.dart';
import 'security_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Paramèt Aplikasyon an')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Kont & Idantite'),
          _tile(context, Icons.person_outline, 'Modifye Pwofil Mwen', '${user?.fullName ?? ''} • ${user?.city ?? ''}', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
          }),
          _tile(context, Icons.verified_user_outlined, 'Verifikasyon KYC (18+)', 'Estati: ${user?.kycStatus ?? 'NOT_SUBMITTED'}', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const KycVerificationScreen()));
          }),
          _tile(context, Icons.lock_outline, 'Sekirite & Kòd PIN', 'Chanje kòd PIN koneksyon w', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SecurityScreen()));
          }),
          const SizedBox(height: 16),
          _sectionTitle('Pèsonalizasyon & Son'),
          _tile(context, Icons.color_lens_outlined, 'Tèm Aplikasyon an', 'Chanje koulè entèfas la', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AppThemeScreen()));
          }),
          _tile(context, Icons.grid_on_rounded, 'Tèm Tablo Lido a', 'Chwazi stil tablo jwèt ou', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const BoardThemeScreen()));
          }),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined, color: AppTheme.goldPrimary),
            title: const Text('Son Jwèt la'),
            value: settings.soundEnabled,
            onChanged: (v) => settings.toggleSound(v),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.vibration, color: AppTheme.goldPrimary),
            title: const Text('Vibrasyon'),
            value: settings.vibrationEnabled,
            onChanged: (v) => settings.toggleVibration(v),
          ),
          const SizedBox(height: 16),
          _sectionTitle('Kominote & Asistans'),
          _tile(context, Icons.share_outlined, 'Pataje ak Zanmi w', 'Kòd ou: ${user?.referralCode ?? ''}', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ShareFriendsScreen()));
          }),
          _tile(context, Icons.support_agent, 'Asistans & Chat Live Sèvis Kliyan', 'Pale ak ekip nou an an dirèk', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen()));
          }),
          const SizedBox(height: 16),
          _sectionTitle('Legal & Jesyon Kont'),
          _tile(context, Icons.privacy_tip_outlined, 'Politik & Konfidansyalite', 'Pwoteksyon done pèsonèl ou', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()));
          }),
          _tile(context, Icons.gavel_outlined, 'Kondisyon Itilizasyon', 'Règ Lido Lakay 18+', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsConditionsScreen()));
          }),
          _tile(context, Icons.delete_forever_outlined, 'Siprime Kont Mwen', 'Efase kont ou definitifman', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const DeleteAccountScreen()));
          }, isDanger: true),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.ludoRed, foregroundColor: Colors.white),
            onPressed: () async {
              await auth.logout();
              if (!context.mounted) {
                return;
              }
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const PhoneCheckScreen()), (_) => false);
            },
            icon: const Icon(Icons.logout),
            label: const Text('Dekonekte'),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.goldPrimary, letterSpacing: 1),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap, {bool isDanger = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: isDanger ? AppTheme.ludoRed : AppTheme.goldPrimary),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: isDanger ? AppTheme.ludoRed : null)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}