import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/feedback_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../home/lobby_screen.dart';
import '../onboarding/welcome_auth_screen.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _showChangePasswordDialog(BuildContext context) {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool saving = false;
    String? localError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFFF3F8FF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.vpn_key_rounded, color: Color(0xFFFFB300), size: 26),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Chanje Modpas',
                  style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: oldCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: '1. Ansyen Modpas la',
                    counterText: '',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: '2. Nouvo Modpas la',
                    counterText: '',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: '3. Verifye Nouvo Modpas la',
                    counterText: '',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                if (localError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    localError!,
                    style: const TextStyle(color: Color(0xFFD32F2F), fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Anile', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: saving
                  ? null
                  : () async {
                      final oldPin = oldCtrl.text.trim();
                      final newPin = newCtrl.text.trim();
                      final confirmPin = confirmCtrl.text.trim();

                      if (oldPin.length < 4) {
                        setDlgState(() => localError = 'Antre ansyen modpas ou (4 a 6 chif).');
                        return;
                      }
                      if (newPin.length < 4) {
                        setDlgState(() => localError = 'Nouvo modpas la dwe gen 4 a 6 chif.');
                        return;
                      }
                      if (newPin != confirmPin) {
                        setDlgState(() => localError = 'De nouvo modpas yo pa menm! Verifye yo.');
                        return;
                      }

                      setDlgState(() {
                        saving = true;
                        localError = null;
                      });

                      final auth = context.read<AuthProvider>();
                      final ok = await auth.changePin(oldPin, newPin);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: ok ? const Color(0xFF1DB954) : const Color(0xFFD32F2F),
                          content: Text(
                            ok ? 'Modpas ou chanje ak siksè!' : (auth.error ?? 'Ansyen modpas la pa kòrèk'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      );
                    },
              child: saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Anrejistre', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Color(0xFFE53935), size: 28),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Dekonekte Kont la',
                style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ),
          ],
        ),
        content: const Text(
          'Èske ou vle dekonekte kont ou vrèman?',
          style: TextStyle(color: Color(0xFF1A3268), fontSize: 15, fontWeight: FontWeight.w700),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE0E7FF),
              foregroundColor: const Color(0xFF072166),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () {
              FeedbackService.playTap();
              Navigator.pop(ctx);
            },
            child: const Text('Non', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () async {
              FeedbackService.playTap();
              Navigator.pop(ctx);
              await context.read<AuthProvider>().logout();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const WelcomeAuthScreen()),
                (_) => false,
              );
            },
            child: const Text('Wi', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    final pinCtrl = TextEditingController();
    bool deleting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFFFFF5F5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFE53935), width: 2.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFE53935), size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Efase Kont Mwen',
                  style: TextStyle(color: Color(0xFFB71C1C), fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Aksyon sa a ap efase kont ou ak tout done ou yo nèt. Antre modpas ou pou konfime:',
                style: TextStyle(color: Color(0xFF333333), fontSize: 13.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'Modpas Sekirite',
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.pop(ctx),
              child: const Text('Anile', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: deleting
                  ? null
                  : () async {
                      final pin = pinCtrl.text.trim();
                      if (pin.length < 4) return;
                      setDlgState(() => deleting = true);
                      final auth = context.read<AuthProvider>();
                      final ok = await auth.deleteAccount(pin);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!context.mounted) return;
                      if (ok) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const WelcomeAuthScreen()),
                          (_) => false,
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(auth.error ?? 'Modpas la pa kòrèk')),
                        );
                      }
                    },
              child: deleting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Konfime Efase', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfoDialog(String title, String body) {
    FeedbackService.playTap();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.2),
        ),
        title: Text(
          title,
          style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 18),
        ),
        content: Text(body, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 14, height: 1.4)),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFC815),
              foregroundColor: const Color(0xFF072166),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  static const String _currentAppVersion = '1.0.0';

  int _compareVersion(String latest, String current) {
    final a = latest.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final b = current.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    FeedbackService.playTap();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFC815))),
    );

    String latestVersion = _currentAppVersion;
    String apkUrl = 'https://lido-lakay-3659.web.app/lido-lakay.apk';
    String notes = 'Tout fonksyonalite yo ajou.';
    bool fetchOk = false;

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://lido-lakay-3659.web.app/app-version.json');
      final data = res.data is Map ? res.data as Map : {};
      if (data['version'] != null && data['version'].toString().trim().isNotEmpty) {
        latestVersion = data['version'].toString().trim();
      }
      if (data['apkUrl'] != null && data['apkUrl'].toString().trim().isNotEmpty) {
        apkUrl = data['apkUrl'].toString().trim();
      }
      if (data['notes'] != null && data['notes'].toString().trim().isNotEmpty) {
        notes = data['notes'].toString().trim();
      }
      fetchOk = true;
    } catch (_) {}

    if (!context.mounted) return;
    Navigator.pop(context);

    final hasUpdate = fetchOk && _compareVersion(latestVersion, _currentAppVersion) > 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: Row(
          children: [
            Icon(
              hasUpdate ? Icons.system_update_rounded : Icons.verified_rounded,
              color: hasUpdate ? const Color(0xFFE53935) : const Color(0xFF1DB954),
              size: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasUpdate ? 'Nouvo Mizajou Disponib (v$latestVersion)' : 'Aplikasyon an Ajou',
                style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasUpdate
                  ? 'Vèsyon aktyèl ou: v$_currentAppVersion → Nouvo vèsyon: v$latestVersion'
                  : (fetchOk
                      ? 'Ou deja sou dènye vèsyon Lido Lakay la (v$_currentAppVersion).'
                      : 'Pa ka verifye sèvè a kounye a. Vèsyon enstale: v$_currentAppVersion.'),
              style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            Text(notes, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 13.5, height: 1.35)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
          ),
          if (hasUpdate)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(apkUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Telechaje APK', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();
    final user = auth.user;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgGradient = isDark
        ? const [Color(0xFF081436), Color(0xFF040B22), Color(0xFF020614)]
        : const [Color(0xFF1A7BFF), Color(0xFF0D5CE6), Color(0xFF073BB0)];

    final fullName = (user?.fullName.isNotEmpty ?? false) ? user!.fullName : 'Jwè LidoLakay';
    final level = user?.level ?? 1;
    final avatarUrl = AppConstants.resolveMediaUrl(user?.avatarUrl);
    final rawCode = (user?.referralCode.isNotEmpty ?? false)
        ? user!.referralCode
        : (user?.id.isNotEmpty ?? false)
            ? user!.id.substring(0, user.id.length >= 6 ? 6 : user.id.length).toUpperCase()
            : 'LTG123456';

    final themeModeKey = settings.appTheme; // 'auto', 'light', 'dark_gold'

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: bgGradient,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 1. BA ANLÈ
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _TopCircleBtn(
                      icon: Icons.arrow_back_ios_new_rounded,
                      bgColors: const [Color(0xFFFFE047), Color(0xFFFFB300)],
                      iconColor: const Color(0xFF06237A),
                      borderColor: const Color(0xFFFFF59D),
                      onTap: () {
                        FeedbackService.playTap();
                        Navigator.maybePop(context);
                      },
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
                            'Jwe • Amize • Pataje',
                            style: TextStyle(
                              color: Color(0xFF06237A),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _TopCircleBtn(
                      icon: Icons.home_rounded,
                      bgColors: const [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                      iconColor: Colors.white,
                      borderColor: const Color(0xFF90CAF9),
                      onTap: () {
                        FeedbackService.playTap();
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LobbyScreen()),
                          (_) => false,
                        );
                      },
                    ),
                  ],
                ),
              ),

              // 2. KONTNI KI KA DEFILE
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // CAPSULE TIT "PARAMÈT"
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 7),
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
                              Icon(Icons.settings_rounded, color: Colors.white, size: 24),
                              SizedBox(width: 8),
                              Text(
                                'Paramèt',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // SEKSYON 1: KONNEN KONT MWEN
                      _SectionCard(
                        isDark: isDark,
                        badgeIcon: Icons.person_rounded,
                        badgeIconColor: const Color(0xFFFFD11A),
                        badgeTitle: 'Konnen Kont Mwen',
                        child: Row(
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                                ),
                                border: Border.all(color: const Color(0xFFFFC815), width: 3),
                              ),
                              child: ClipOval(
                                child: avatarUrl.isNotEmpty
                                    ? Image.network(
                                        avatarUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, size: 42, color: Colors.white),
                                      )
                                    : const Icon(Icons.person_rounded, size: 42, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isDark ? Colors.white : const Color(0xFF072166),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 20),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Nivo $level',
                                        style: TextStyle(
                                          color: isDark ? const Color(0xFFFFD11A) : const Color(0xFF072166),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF172D6B) : const Color(0xFFD6E6FF),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'ID: $rawCode',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isDark ? Colors.white : const Color(0xFF0D3B8E),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFC815),
                                foregroundColor: const Color(0xFF072166),
                                elevation: 2,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(color: Color(0xFFFFF59D), width: 1.5),
                                ),
                              ),
                              onPressed: () async {
                                FeedbackService.playTap();
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                                if (!context.mounted) return;
                                await context.read<AuthProvider>().refreshProfile();
                              },
                              icon: const Icon(Icons.edit_rounded, color: Color(0xFF0D47A1), size: 18),
                              label: const Text(
                                'Modifye\nPwofil',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, height: 1.1),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // SEKSYON 2: NOTIFIKASYON (ABÒNMAN REYÈL SOU FCM TOPICS)
                      _SectionCard(
                        isDark: isDark,
                        badgeIcon: Icons.notifications_rounded,
                        badgeIconColor: const Color(0xFFFFD11A),
                        badgeTitle: 'Notifikasyon',
                        trailingBadge: _GreenSwitch(
                          value: settings.notifMaster,
                          onChanged: (v) {
                            FeedbackService.playTap();
                            settings.setNotifMaster(v);
                          },
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Resevwa notifikasyon sou:',
                              style: TextStyle(
                                color: isDark ? Colors.white : const Color(0xFF072166),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _SwitchRow(
                              isDark: isDark,
                              icon: Icons.emoji_events_rounded,
                              iconColor: const Color(0xFFFFB300),
                              label: 'Konpetisyon ak klasman',
                              value: settings.notifCompetition,
                              onChanged: (v) {
                                FeedbackService.playTap();
                                settings.setNotifCategory('competition', v);
                              },
                            ),
                            _SwitchRow(
                              isDark: isDark,
                              icon: Icons.card_giftcard_rounded,
                              iconColor: const Color(0xFFE53935),
                              label: 'Bonis ak pwomosyon',
                              value: settings.notifBonus,
                              onChanged: (v) {
                                FeedbackService.playTap();
                                settings.setNotifCategory('bonus', v);
                              },
                            ),
                            _SwitchRow(
                              isDark: isDark,
                              icon: Icons.groups_rounded,
                              iconColor: const Color(0xFF42A5F5),
                              label: 'Envitasyon zanmi',
                              value: settings.notifFriends,
                              onChanged: (v) {
                                FeedbackService.playTap();
                                settings.setNotifCategory('friends', v);
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // SEKSYON 3: SON & VIBRASYON (FONKSYON REYÈL)
                      _SectionCard(
                        isDark: isDark,
                        badgeIcon: Icons.volume_up_rounded,
                        badgeIconColor: Colors.white,
                        badgeTitle: 'Son & Vibrasyon',
                        child: Column(
                          children: [
                            _SwitchRow(
                              isDark: isDark,
                              icon: Icons.music_note_rounded,
                              iconColor: const Color(0xFF42A5F5),
                              label: 'Son jwèt la',
                              value: settings.soundEnabled,
                              onChanged: (v) => settings.toggleSound(v),
                            ),
                            _SwitchRow(
                              isDark: isDark,
                              icon: Icons.vibration_rounded,
                              iconColor: const Color(0xFF42A5F5),
                              label: 'Vibrasyon',
                              value: settings.vibrationEnabled,
                              onChanged: (v) => settings.toggleVibration(v),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // SEKSYON 4: APARANS (MÒD EKRI: OTOMATIK | LIMYÈ | FÈNWA)
                      _SectionCard(
                        isDark: isDark,
                        badgeIcon: Icons.wb_sunny_rounded,
                        badgeIconColor: const Color(0xFFFFD11A),
                        badgeTitle: 'Aparans',
                        child: Row(
                          children: [
                            const Icon(Icons.palette_rounded, color: Color(0xFF42A5F5), size: 24),
                            const SizedBox(width: 8),
                            Text(
                              'Mòd Ekri',
                              style: TextStyle(
                                color: isDark ? Colors.white : const Color(0xFF072166),
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF172D6B) : const Color(0xFFE3ECFF),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFF90CAF9)),
                                ),
                                child: Row(
                                  children: [
                                    _ThemeChip(
                                      isDark: isDark,
                                      label: 'Otomatik',
                                      selected: themeModeKey == 'auto',
                                      onTap: () {
                                        FeedbackService.playTap();
                                        settings.setAppTheme('auto');
                                      },
                                    ),
                                    _ThemeChip(
                                      isDark: isDark,
                                      label: 'Limyè',
                                      selected: themeModeKey == 'light',
                                      onTap: () {
                                        FeedbackService.playTap();
                                        settings.setAppTheme('light');
                                      },
                                    ),
                                    _ThemeChip(
                                      isDark: isDark,
                                      label: 'Fènwa',
                                      selected: themeModeKey == 'dark_gold',
                                      onTap: () {
                                        FeedbackService.playTap();
                                        settings.setAppTheme('dark_gold');
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // SEKSYON 5: SEKIRITE (CHANJE MODPAS & DEKONEKTE KONT LA)
                      _SectionCard(
                        isDark: isDark,
                        badgeIcon: Icons.shield_rounded,
                        badgeIconColor: const Color(0xFFFFD11A),
                        badgeTitle: 'Sekirite',
                        child: Column(
                          children: [
                            _ActionLinkRow(
                              isDark: isDark,
                              icon: Icons.vpn_key_rounded,
                              iconColor: const Color(0xFFFFB300),
                              label: 'Chanje Modpas',
                              textColor: isDark ? Colors.white : const Color(0xFF072166),
                              onTap: () {
                                FeedbackService.playTap();
                                _showChangePasswordDialog(context);
                              },
                            ),
                            Divider(height: 12, color: isDark ? Colors.white24 : const Color(0xFFD6E4FF)),
                            _ActionLinkRow(
                              isDark: isDark,
                              icon: Icons.logout_rounded,
                              iconColor: const Color(0xFFFF5252),
                              label: 'Dekonekte Kont la',
                              textColor: isDark ? const Color(0xFFFF8A80) : const Color(0xFFD32F2F),
                              onTap: () {
                                FeedbackService.playTap();
                                _showLogoutConfirmDialog(context);
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // SEKSYON 6: ÈD & ENFÒMASYON
                      _SectionCard(
                        isDark: isDark,
                        badgeIcon: Icons.info_rounded,
                        badgeIconColor: Colors.white,
                        badgeTitle: 'Èd & Enfòmasyon',
                        child: Column(
                          children: [
                            _ActionLinkRow(
                              isDark: isDark,
                              icon: Icons.headset_mic_rounded,
                              iconColor: const Color(0xFF42A5F5),
                              label: 'Sant Èd',
                              textColor: isDark ? Colors.white : const Color(0xFF072166),
                              onTap: () => _showInfoDialog('Sant Èd LidoLakay', 'Ekip sipò nou an la 24/7 pou ede ou.\nImèl: lidolakay@gmail.com'),
                            ),
                            Divider(height: 10, color: isDark ? Colors.white24 : const Color(0xFFD6E4FF)),
                            _ActionLinkRow(
                              isDark: isDark,
                              icon: Icons.description_rounded,
                              iconColor: const Color(0xFF42A5F5),
                              label: 'Tèm ak Kondisyon',
                              textColor: isDark ? Colors.white : const Color(0xFF072166),
                              onTap: () => _showInfoDialog('Tèm ak Kondisyon', 'LidoLakay se yon platfòm jwèt Lido ak konpetisyon ki respekte règ jistis ak sekirite pou tout jwè yo.'),
                            ),
                            Divider(height: 10, color: isDark ? Colors.white24 : const Color(0xFFD6E4FF)),
                            _ActionLinkRow(
                              isDark: isDark,
                              icon: Icons.verified_user_rounded,
                              iconColor: const Color(0xFF42A5F5),
                              label: 'Règleman Privasite',
                              textColor: isDark ? Colors.white : const Color(0xFF072166),
                              onTap: () => _showInfoDialog('Règleman Privasite', 'Tout enfòmasyon pèsonèl ou ak modpas ou yo pwoteje epi chifre sou sèvè LidoLakay.'),
                            ),
                            Divider(height: 10, color: isDark ? Colors.white24 : const Color(0xFFD6E4FF)),
                            _ActionLinkRow(
                              isDark: isDark,
                              icon: Icons.info_rounded,
                              iconColor: const Color(0xFF42A5F5),
                              label: 'Sou LidoLakay',
                              textColor: isDark ? Colors.white : const Color(0xFF072166),
                              trailingText: 'v1.0.0',
                              onTap: () => _showInfoDialog('Sou LidoLakay', 'LidoLakay v1.0.0\nJwe • Amize • Pataje\nPi plis pase yon jwèt!'),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // GWO BOUTON WOUJ "EFASE KONT MWEN"
                      GestureDetector(
                        onTap: () {
                          FeedbackService.playTap();
                          _showDeleteAccountDialog(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFF4B4B), Color(0xFFC62828)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: const Color(0xFFFFCDD2), width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.delete_forever_rounded, color: Colors.white, size: 26),
                              SizedBox(width: 8),
                              Text(
                                'Efase Kont Mwen',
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

                      const Text(
                        '—  LidoLakay, pi plis pase yon jwèt !  —',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          fontStyle: FontStyle.italic,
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

class _TopCircleBtn extends StatelessWidget {
  final IconData icon;
  final List<Color> bgColors;
  final Color iconColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _TopCircleBtn({
    required this.icon,
    required this.bgColors,
    required this.iconColor,
    required this.borderColor,
    required this.onTap,
  });

  static const String _currentAppVersion = '1.0.0';

  int _compareVersion(String latest, String current) {
    final a = latest.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final b = current.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    FeedbackService.playTap();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFC815))),
    );

    String latestVersion = _currentAppVersion;
    String apkUrl = 'https://lido-lakay-3659.web.app/lido-lakay.apk';
    String notes = 'Tout fonksyonalite yo ajou.';
    bool fetchOk = false;

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://lido-lakay-3659.web.app/app-version.json');
      final data = res.data is Map ? res.data as Map : {};
      if (data['version'] != null && data['version'].toString().trim().isNotEmpty) {
        latestVersion = data['version'].toString().trim();
      }
      if (data['apkUrl'] != null && data['apkUrl'].toString().trim().isNotEmpty) {
        apkUrl = data['apkUrl'].toString().trim();
      }
      if (data['notes'] != null && data['notes'].toString().trim().isNotEmpty) {
        notes = data['notes'].toString().trim();
      }
      fetchOk = true;
    } catch (_) {}

    if (!context.mounted) return;
    Navigator.pop(context);

    final hasUpdate = fetchOk && _compareVersion(latestVersion, _currentAppVersion) > 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: Row(
          children: [
            Icon(
              hasUpdate ? Icons.system_update_rounded : Icons.verified_rounded,
              color: hasUpdate ? const Color(0xFFE53935) : const Color(0xFF1DB954),
              size: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasUpdate ? 'Nouvo Mizajou Disponib (v$latestVersion)' : 'Aplikasyon an Ajou',
                style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasUpdate
                  ? 'Vèsyon aktyèl ou: v$_currentAppVersion → Nouvo vèsyon: v$latestVersion'
                  : (fetchOk
                      ? 'Ou deja sou dènye vèsyon Lido Lakay la (v$_currentAppVersion).'
                      : 'Pa ka verifye sèvè a kounye a. Vèsyon enstale: v$_currentAppVersion.'),
              style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            Text(notes, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 13.5, height: 1.35)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
          ),
          if (hasUpdate)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(apkUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Telechaje APK', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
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

class _SectionCard extends StatelessWidget {
  final bool isDark;
  final IconData badgeIcon;
  final Color badgeIconColor;
  final String badgeTitle;
  final Widget? trailingBadge;
  final Widget child;

  const _SectionCard({
    required this.isDark,
    required this.badgeIcon,
    required this.badgeIconColor,
    required this.badgeTitle,
    this.trailingBadge,
    required this.child,
  });

  static const String _currentAppVersion = '1.0.0';

  int _compareVersion(String latest, String current) {
    final a = latest.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final b = current.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    FeedbackService.playTap();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFC815))),
    );

    String latestVersion = _currentAppVersion;
    String apkUrl = 'https://lido-lakay-3659.web.app/lido-lakay.apk';
    String notes = 'Tout fonksyonalite yo ajou.';
    bool fetchOk = false;

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://lido-lakay-3659.web.app/app-version.json');
      final data = res.data is Map ? res.data as Map : {};
      if (data['version'] != null && data['version'].toString().trim().isNotEmpty) {
        latestVersion = data['version'].toString().trim();
      }
      if (data['apkUrl'] != null && data['apkUrl'].toString().trim().isNotEmpty) {
        apkUrl = data['apkUrl'].toString().trim();
      }
      if (data['notes'] != null && data['notes'].toString().trim().isNotEmpty) {
        notes = data['notes'].toString().trim();
      }
      fetchOk = true;
    } catch (_) {}

    if (!context.mounted) return;
    Navigator.pop(context);

    final hasUpdate = fetchOk && _compareVersion(latestVersion, _currentAppVersion) > 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: Row(
          children: [
            Icon(
              hasUpdate ? Icons.system_update_rounded : Icons.verified_rounded,
              color: hasUpdate ? const Color(0xFFE53935) : const Color(0xFF1DB954),
              size: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasUpdate ? 'Nouvo Mizajou Disponib (v$latestVersion)' : 'Aplikasyon an Ajou',
                style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasUpdate
                  ? 'Vèsyon aktyèl ou: v$_currentAppVersion → Nouvo vèsyon: v$latestVersion'
                  : (fetchOk
                      ? 'Ou deja sou dènye vèsyon Lido Lakay la (v$_currentAppVersion).'
                      : 'Pa ka verifye sèvè a kounye a. Vèsyon enstale: v$_currentAppVersion.'),
              style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            Text(notes, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 13.5, height: 1.35)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
          ),
          if (hasUpdate)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(apkUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Telechaje APK', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0E1F4D) : const Color(0xFFF3F8FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? const Color(0xFF3964C4) : const Color(0xFF90CAF9), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1565C0), Color(0xFF072166)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, color: badgeIconColor, size: 17),
                    const SizedBox(width: 6),
                    Text(
                      badgeTitle,
                      style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              if (trailingBadge != null) trailingBadge!,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _GreenSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _GreenSwitch({required this.value, required this.onChanged});

  static const String _currentAppVersion = '1.0.0';

  int _compareVersion(String latest, String current) {
    final a = latest.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final b = current.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    FeedbackService.playTap();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFC815))),
    );

    String latestVersion = _currentAppVersion;
    String apkUrl = 'https://lido-lakay-3659.web.app/lido-lakay.apk';
    String notes = 'Tout fonksyonalite yo ajou.';
    bool fetchOk = false;

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://lido-lakay-3659.web.app/app-version.json');
      final data = res.data is Map ? res.data as Map : {};
      if (data['version'] != null && data['version'].toString().trim().isNotEmpty) {
        latestVersion = data['version'].toString().trim();
      }
      if (data['apkUrl'] != null && data['apkUrl'].toString().trim().isNotEmpty) {
        apkUrl = data['apkUrl'].toString().trim();
      }
      if (data['notes'] != null && data['notes'].toString().trim().isNotEmpty) {
        notes = data['notes'].toString().trim();
      }
      fetchOk = true;
    } catch (_) {}

    if (!context.mounted) return;
    Navigator.pop(context);

    final hasUpdate = fetchOk && _compareVersion(latestVersion, _currentAppVersion) > 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: Row(
          children: [
            Icon(
              hasUpdate ? Icons.system_update_rounded : Icons.verified_rounded,
              color: hasUpdate ? const Color(0xFFE53935) : const Color(0xFF1DB954),
              size: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasUpdate ? 'Nouvo Mizajou Disponib (v$latestVersion)' : 'Aplikasyon an Ajou',
                style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasUpdate
                  ? 'Vèsyon aktyèl ou: v$_currentAppVersion → Nouvo vèsyon: v$latestVersion'
                  : (fetchOk
                      ? 'Ou deja sou dènye vèsyon Lido Lakay la (v$_currentAppVersion).'
                      : 'Pa ka verifye sèvè a kounye a. Vèsyon enstale: v$_currentAppVersion.'),
              style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            Text(notes, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 13.5, height: 1.35)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
          ),
          if (hasUpdate)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(apkUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Telechaje APK', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: const Color(0xFF1DB954),
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: Colors.grey.shade400,
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  static const String _currentAppVersion = '1.0.0';

  int _compareVersion(String latest, String current) {
    final a = latest.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final b = current.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    FeedbackService.playTap();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFC815))),
    );

    String latestVersion = _currentAppVersion;
    String apkUrl = 'https://lido-lakay-3659.web.app/lido-lakay.apk';
    String notes = 'Tout fonksyonalite yo ajou.';
    bool fetchOk = false;

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://lido-lakay-3659.web.app/app-version.json');
      final data = res.data is Map ? res.data as Map : {};
      if (data['version'] != null && data['version'].toString().trim().isNotEmpty) {
        latestVersion = data['version'].toString().trim();
      }
      if (data['apkUrl'] != null && data['apkUrl'].toString().trim().isNotEmpty) {
        apkUrl = data['apkUrl'].toString().trim();
      }
      if (data['notes'] != null && data['notes'].toString().trim().isNotEmpty) {
        notes = data['notes'].toString().trim();
      }
      fetchOk = true;
    } catch (_) {}

    if (!context.mounted) return;
    Navigator.pop(context);

    final hasUpdate = fetchOk && _compareVersion(latestVersion, _currentAppVersion) > 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: Row(
          children: [
            Icon(
              hasUpdate ? Icons.system_update_rounded : Icons.verified_rounded,
              color: hasUpdate ? const Color(0xFFE53935) : const Color(0xFF1DB954),
              size: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasUpdate ? 'Nouvo Mizajou Disponib (v$latestVersion)' : 'Aplikasyon an Ajou',
                style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasUpdate
                  ? 'Vèsyon aktyèl ou: v$_currentAppVersion → Nouvo vèsyon: v$latestVersion'
                  : (fetchOk
                      ? 'Ou deja sou dènye vèsyon Lido Lakay la (v$_currentAppVersion).'
                      : 'Pa ka verifye sèvè a kounye a. Vèsyon enstale: v$_currentAppVersion.'),
              style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            Text(notes, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 13.5, height: 1.35)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
          ),
          if (hasUpdate)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(apkUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Telechaje APK', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF072166),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _GreenSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  final bool isDark;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChip({required this.isDark, required this.label, required this.selected, required this.onTap});

  static const String _currentAppVersion = '1.0.0';

  int _compareVersion(String latest, String current) {
    final a = latest.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final b = current.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    FeedbackService.playTap();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFC815))),
    );

    String latestVersion = _currentAppVersion;
    String apkUrl = 'https://lido-lakay-3659.web.app/lido-lakay.apk';
    String notes = 'Tout fonksyonalite yo ajou.';
    bool fetchOk = false;

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://lido-lakay-3659.web.app/app-version.json');
      final data = res.data is Map ? res.data as Map : {};
      if (data['version'] != null && data['version'].toString().trim().isNotEmpty) {
        latestVersion = data['version'].toString().trim();
      }
      if (data['apkUrl'] != null && data['apkUrl'].toString().trim().isNotEmpty) {
        apkUrl = data['apkUrl'].toString().trim();
      }
      if (data['notes'] != null && data['notes'].toString().trim().isNotEmpty) {
        notes = data['notes'].toString().trim();
      }
      fetchOk = true;
    } catch (_) {}

    if (!context.mounted) return;
    Navigator.pop(context);

    final hasUpdate = fetchOk && _compareVersion(latestVersion, _currentAppVersion) > 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: Row(
          children: [
            Icon(
              hasUpdate ? Icons.system_update_rounded : Icons.verified_rounded,
              color: hasUpdate ? const Color(0xFFE53935) : const Color(0xFF1DB954),
              size: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasUpdate ? 'Nouvo Mizajou Disponib (v$latestVersion)' : 'Aplikasyon an Ajou',
                style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasUpdate
                  ? 'Vèsyon aktyèl ou: v$_currentAppVersion → Nouvo vèsyon: v$latestVersion'
                  : (fetchOk
                      ? 'Ou deja sou dènye vèsyon Lido Lakay la (v$_currentAppVersion).'
                      : 'Pa ka verifye sèvè a kounye a. Vèsyon enstale: v$_currentAppVersion.'),
              style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            Text(notes, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 13.5, height: 1.35)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
          ),
          if (hasUpdate)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(apkUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Telechaje APK', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFFC815) : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected
                  ? const Color(0xFF072166)
                  : (isDark ? Colors.white : const Color(0xFF072166)),
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionLinkRow extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color textColor;
  final String? trailingText;
  final VoidCallback onTap;

  const _ActionLinkRow({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.textColor,
    this.trailingText,
    required this.onTap,
  });

  static const String _currentAppVersion = '1.0.0';

  int _compareVersion(String latest, String current) {
    final a = latest.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final b = current.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    final len = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < len; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }

  Future<void> _checkForAppUpdate(BuildContext context) async {
    FeedbackService.playTap();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFFC815))),
    );

    String latestVersion = _currentAppVersion;
    String apkUrl = 'https://lido-lakay-3659.web.app/lido-lakay.apk';
    String notes = 'Tout fonksyonalite yo ajou.';
    bool fetchOk = false;

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://lido-lakay-3659.web.app/app-version.json');
      final data = res.data is Map ? res.data as Map : {};
      if (data['version'] != null && data['version'].toString().trim().isNotEmpty) {
        latestVersion = data['version'].toString().trim();
      }
      if (data['apkUrl'] != null && data['apkUrl'].toString().trim().isNotEmpty) {
        apkUrl = data['apkUrl'].toString().trim();
      }
      if (data['notes'] != null && data['notes'].toString().trim().isNotEmpty) {
        notes = data['notes'].toString().trim();
      }
      fetchOk = true;
    } catch (_) {}

    if (!context.mounted) return;
    Navigator.pop(context);

    final hasUpdate = fetchOk && _compareVersion(latestVersion, _currentAppVersion) > 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFFFC815), width: 2.5),
        ),
        title: Row(
          children: [
            Icon(
              hasUpdate ? Icons.system_update_rounded : Icons.verified_rounded,
              color: hasUpdate ? const Color(0xFFE53935) : const Color(0xFF1DB954),
              size: 26,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasUpdate ? 'Nouvo Mizajou Disponib (v$latestVersion)' : 'Aplikasyon an Ajou',
                style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasUpdate
                  ? 'Vèsyon aktyèl ou: v$_currentAppVersion → Nouvo vèsyon: v$latestVersion'
                  : (fetchOk
                      ? 'Ou deja sou dènye vèsyon Lido Lakay la (v$_currentAppVersion).'
                      : 'Pa ka verifye sèvè a kounye a. Vèsyon enstale: v$_currentAppVersion.'),
              style: const TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            Text(notes, style: const TextStyle(color: Color(0xFF1A3268), fontSize: 13.5, height: 1.35)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.bold)),
          ),
          if (hasUpdate)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC815),
                foregroundColor: const Color(0xFF072166),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final uri = Uri.parse(apkUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Telechaje APK', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: TextStyle(
                  color: isDark ? Colors.white70 : const Color(0xFF334E88),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Icon(Icons.chevron_right_rounded, color: isDark ? Colors.white70 : const Color(0xFF0D47A1), size: 22),
          ],
        ),
      ),
    );
  }
}