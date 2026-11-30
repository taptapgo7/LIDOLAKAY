import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/agent_dashboard_screen.dart';
import 'screens/agent_intro_screen.dart';
import 'screens/agent_login_screen.dart';
import 'services/firebase_agent_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseAgentService.instance.ensureInitialized();
  runApp(const LidoLakayAgentApp());
}

class LidoLakayAgentApp extends StatelessWidget {
  const LidoLakayAgentApp({super.key});

  static const Color inkBlack = Color(0xFF0A0E17);
  static const Color navyCard = Color(0xFF121A2B);
  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color emeraldAccent = Color(0xFF10B981);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lido Lakay - Ajan Otorize',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: inkBlack,
        colorScheme: const ColorScheme.dark(
          primary: goldPrimary,
          secondary: emeraldAccent,
          surface: navyCard,
        ),
      ),
      home: const AgentEntryGate(),
    );
  }
}

class AgentEntryGate extends StatefulWidget {
  const AgentEntryGate({super.key});

  @override
  State<AgentEntryGate> createState() => _AgentEntryGateState();
}

class _AgentEntryGateState extends State<AgentEntryGate> {
  bool _checking = true;
  bool _introSeen = false;
  bool _hasToken = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _introSeen = prefs.getBool('agent_intro_seen') ?? false;
      _hasToken = (prefs.getString('agent_auth_token') ?? '').isNotEmpty;
      _checking = false;
    });
  }

  Future<void> _completeIntro() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('agent_intro_seen', true);
    if (!mounted) return;
    setState(() => _introSeen = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: LidoLakayAgentApp.goldPrimary),
        ),
      );
    }
    if (!_introSeen) {
      return AgentIntroScreen(onFinishIntro: _completeIntro);
    }
    if (!_hasToken) {
      return AgentLoginScreen(
        onLoggedIn: () => setState(() => _hasToken = true),
        onReplayIntro: () => setState(() => _introSeen = false),
      );
    }
    return AgentDashboardScreen(
      onLogout: () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('agent_auth_token');
        if (!mounted) return;
        setState(() => _hasToken = false);
      },
      onReplayIntro: () => setState(() => _introSeen = false),
    );
  }
}