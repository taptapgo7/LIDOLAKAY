import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../support/support_hub_screen.dart';
import '../wallet/wallet_screen.dart';
import 'edit_profile_screen.dart';
import 'friends_list_screen.dart';
import 'my_bonuses_screen.dart';
import 'player_stats_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<AuthProvider>().refreshProfile();
    });
  }

  Future<void> _pickAndUploadAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 720,
      maxHeight: 720,
      imageQuality: 80,
    );
    if (picked == null || !mounted) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.updatePreferences(avatarFile: File(picked.path));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Foto pwofil ou mete ajou!' : (auth.error ?? 'Erè pandan chajman foto a')),
      ),
    );
  }

  String _formatNumber(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(str[i]);
    }
    return buf.toString();
  }

  int _xpThresholdForLevel(int lvl) {
    if (lvl <= 0) return 0;
    return 150 * lvl + 50 * lvl * lvl;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    final fullName = (user?.fullName.isNotEmpty ?? false) ? user!.fullName : 'Jwè LidoLakay';
    final xp = user?.xp ?? 0;
    final wins = user?.wins ?? 0;
    final losses = user?.losses ?? 0;
    final totalGames = wins + losses;
    final winRate = totalGames > 0 ? ((wins / totalGames) * 100).round() : 0;
    final avatarUrl = AppConstants.resolveMediaUrl(user?.avatarUrl);

    final hasStarted = xp > 0 || totalGames > 0;
    final rawLevel = user?.level ?? 0;
    final level = hasStarted ? (rawLevel > 0 ? rawLevel : 1) : 0;

    final prevReq = level <= 1 ? 0 : _xpThresholdForLevel(level - 1);
    final nextReq = level <= 0 ? 200 : _xpThresholdForLevel(level);
    final span = (nextReq - prevReq) > 0 ? (nextReq - prevReq) : 200;
    final xpInSpan = (xp - prevReq).clamp(0, span);
    final progress = hasStarted ? (xpInSpan / span).clamp(0.03, 1.0) : 0.0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D6EFD),
              Color(0xFF0648C7),
              Color(0xFF032888),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CircleActionButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      bgColors: const [Color(0xFFFFE047), Color(0xFFFFB300)],
                      iconColor: const Color(0xFF06237A),
                      borderColor: const Color(0xFFFFF59D),
                      onTap: () => Navigator.maybePop(context),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1565C0), Color(0xFF082D86)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                              children: [
                                TextSpan(text: 'Lido', style: TextStyle(color: Color(0xFFFFD11A))),
                                TextSpan(text: 'Lakay', style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC815),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Jwe - Amize - Pataje',
                            style: TextStyle(
                              color: Color(0xFF06237A),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _CircleActionButton(
                      icon: Icons.settings_rounded,
                      bgColors: const [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                      iconColor: Colors.white,
                      borderColor: const Color(0xFF90CAF9),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0D47A1), Color(0xFF052275)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.person_rounded, color: Color(0xFFFFD11A), size: 22),
                              SizedBox(width: 8),
                              Text(
                                'Pwofil Mwen',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF42A5F5), Color(0xFFE3F2FD), Color(0xFFF5F9FF)],
                            stops: [0.0, 0.35, 1.0],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.center,
                                  children: [
                                    GestureDetector(
                                      onTap: _pickAndUploadAvatar,
                                      child: Container(
                                        width: 96,
                                        height: 96,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                                          ),
                                          border: Border.all(color: const Color(0xFFFFC815), width: 3.5),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.25),
                                              blurRadius: 8,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: ClipOval(
                                          child: avatarUrl.isNotEmpty
                                              ? Image.network(
                                                  avatarUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) => const Icon(
                                                    Icons.person_rounded,
                                                    size: 56,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.person_rounded,
                                                  size: 56,
                                                  color: Colors.white,
                                                ),
                                        ),
                                      ),
                                    ),
                                    const Positioned(
                                      top: -15,
                                      child: Icon(
                                        Icons.workspace_premium_rounded,
                                        color: Color(0xFFFFC815),
                                        size: 32,
                                        shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
                                      ),
                                    ),
                                    Positioned(
                                      bottom: -2,
                                      right: -2,
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                                          );
                                        },
                                        child: Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0D47A1),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 2),
                                          ),
                                          child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF072166),
                                          fontSize: 23,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 26),
                                          const SizedBox(width: 4),
                                          Text(
                                            level > 0 ? 'Nivo $level' : 'Poko gen nivo',
                                            style: const TextStyle(
                                              color: Color(0xFF072166),
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF06237A),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: const Color(0xFF06237A), width: 1.5),
                                          ),
                                          child: FractionallySizedBox(
                                            alignment: Alignment.centerLeft,
                                            widthFactor: progress,
                                            child: Container(
                                              decoration: const BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Center(
                                        child: Text(
                                          hasStarted
                                              ? '${_formatNumber(xpInSpan)} / ${_formatNumber(span)} XP'
                                              : '0 / 200 XP',
                                          style: const TextStyle(
                                            color: Color(0xFF072166),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniStatCard(
                                    icon: Icons.emoji_events_rounded,
                                    iconColor: const Color(0xFFFFB300),
                                    label: 'Total Pati',
                                    value: _formatNumber(totalGames),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _MiniStatCard(
                                    icon: Icons.military_tech_rounded,
                                    iconColor: const Color(0xFFFFA000),
                                    label: 'Pousantaj Viktwa',
                                    value: '$winRate%',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _MiniStatCard(
                                    icon: Icons.bolt_rounded,
                                    iconColor: const Color(0xFF1565C0),
                                    label: 'Total XP',
                                    value: _formatNumber(xp),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            final authProv = context.read<AuthProvider>();
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const WalletScreen()),
                            ).then((_) => authProv.refreshProfile());
                          },
                          child: Ink(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFD54F).withValues(alpha: 0.45),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.account_balance_wallet_rounded,
                                    color: Color(0xFF0D47A1),
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Text(
                                    'Bous',
                                    style: TextStyle(
                                      color: Color(0xFF072166),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Color(0xFF0D47A1),
                                  size: 30,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _ProfileMenuTile(
                        icon: Icons.emoji_events_rounded,
                        iconColor: const Color(0xFFFFB300),
                        title: 'Reyalizasyon Mwen',
                        subtitle: 'Gade estatistik, evolisyon ak meday mwen',
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerStatsScreen())),
                      ),
                      const SizedBox(height: 8),
                      _ProfileMenuTile(
                        icon: Icons.people_alt_rounded,
                        iconColor: const Color(0xFF1976D2),
                        title: 'Zanmi Mwen yo',
                        subtitle: 'Gade lis zanmi mwen yo',
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FriendsListScreen())),
                      ),
                      const SizedBox(height: 8),
                      _ProfileMenuTile(
                        icon: Icons.card_giftcard_rounded,
                        iconColor: const Color(0xFFE53935),
                        title: 'Bonis Mwen',
                        subtitle: 'Bonis envitasyon zanmi & misyon akonpli',
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyBonusesScreen())),
                      ),
                      const SizedBox(height: 8),
                      _ProfileMenuTile(
                        icon: Icons.headset_mic_rounded,
                        iconColor: const Color(0xFF1565C0),
                        title: 'Sipò & Èd',
                        subtitle: 'Kontakte ekip sipò a',
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportHubScreen())),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFF06237A)],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Icon(Icons.monetization_on_rounded, color: Color(0xFFFFC815), size: 42),
                                  Positioned(
                                    top: -10,
                                    child: Icon(
                                      Icons.workspace_premium_rounded,
                                      color: Color(0xFFFFE082),
                                      size: 22,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Kontinye Jwe',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFFFFD11A),
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      'Monte pi wo nan klasman an !',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.star_rounded, color: Color(0xFFFFD11A), size: 38),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final List<Color> bgColors;
  final Color iconColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _CircleActionButton({
    required this.icon,
    required this.bgColors,
    required this.iconColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: bgColors),
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 3)),
          ],
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _MiniStatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBDEFB), width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 5),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF072166),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF072166),
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileMenuTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F8FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF90CAF9), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF072166),
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF334E88),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF0D47A1), size: 28),
            ],
          ),
        ),
      ),
    );
  }
}