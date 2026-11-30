import 'widgets/player_deposit_otp_listener.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'core/services/feedback_service.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/game_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/support_provider.dart';
import 'providers/wallet_provider.dart';
import 'screens/onboarding/splash_screen.dart';

import 'services/agent_socket_listener.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await FeedbackService.init();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase init avètisman: $e');
  }
  runApp(const LidoLakayApp());
}

class LidoLakayApp extends StatelessWidget {
  const LidoLakayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()..loadSettings()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
        ChangeNotifierProvider(create: (_) => GameProvider()),
        ChangeNotifierProvider(create: (_) => SupportProvider()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'Lido Lakay',
            debugShowCheckedModeBanner: false,
            themeMode: settings.themeMode,
            theme: AppTheme.buildTheme('light_royal'),
            darkTheme: AppTheme.buildTheme('dark_gold'),
            builder: (ctx, child) => PlayerDepositOtpListener(child: child ?? const SizedBox.shrink()),
      home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
/// Inisyalize koutye Socket.IO pop-up PIN retrè ajan an sou mobile_app.
final AgentSocketListener lidoAgentSocketListener = AgentSocketListener();

void startLidoAgentWithdrawalListener({
  required String baseUrl,
  required String playerUserId,
  required String playerAuthToken,
  required GlobalKey<NavigatorState> navigatorKey,
  void Function(Map<String, dynamic> resultData)? onWithdrawalCompleted,
}) {
  lidoAgentSocketListener.connect(
    baseUrl: baseUrl,
    playerUserId: playerUserId,
    playerAuthToken: playerAuthToken,
    navigatorKey: navigatorKey,
    onWithdrawalCompleted: onWithdrawalCompleted,
  );
}