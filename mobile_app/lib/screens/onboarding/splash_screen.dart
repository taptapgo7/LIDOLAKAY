import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../auth/app_lock_screen.dart';
import 'intro_screen.dart';
import 'welcome_auth_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    await settings.loadSettings();
    await Future.delayed(const Duration(seconds: 2));

    final prefs = await SharedPreferences.getInstance();
    final seenIntro = prefs.getBool('seen_intro') ?? false;
    final loggedIn = await auth.tryAutoLogin();

    if (!mounted) return;

    // 1. Si jwè a deja gen yon sesyon aktif, li pa janm bezwen wè Intro Splash la ankò -> ale dirèk sou Kòd PIN
    if (loggedIn) {
      if (!seenIntro) {
        await prefs.setBool('seen_intro', true);
      }
      if (auth.user != null) {
        await settings.setAppTheme(auth.user!.appTheme);
        await settings.setBoardTheme(auth.user!.boardTheme);
      }
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AppLockScreen()));
      return;
    }

    // 2. Si se premye fwa tout bon aplikasyon an louvri, make l kòm wè touswit epi montre IntroScreen yon sèl fwa
    if (!seenIntro) {
      await prefs.setBool('seen_intro', true);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const IntroScreen()));
      return;
    }

    // 3. Sinon, ale dirèkteman sou ekran Konekte / Enskri
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WelcomeAuthScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.royalBlue, AppTheme.deepNavy],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: AppTheme.goldPrimary, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.goldPrimary.withValues(alpha: 0.35),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(29),
                child: Image.asset(
                  'assets/images/app_icon.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.casino, size: 80, color: AppTheme.goldPrimary),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'LIDO LAKAY',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppTheme.goldPrimary,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Jwe • Estrateji • Genyen Bon Lajan',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(color: AppTheme.goldPrimary),
          ],
        ),
      ),
    );
  }
}