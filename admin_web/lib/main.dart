import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'core/theme/admin_theme.dart';
import 'providers/admin_auth_provider.dart';
import 'providers/admin_dashboard_provider.dart';
import 'providers/admin_finance_provider.dart';
import 'providers/admin_kyc_provider.dart';
import 'providers/admin_support_provider.dart';
import 'screens/auth/admin_login_screen.dart';
import 'screens/dashboard/admin_shell_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}
  runApp(const LidoLakayAdminApp());
}

class LidoLakayAdminApp extends StatelessWidget {
  const LidoLakayAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AdminAuthProvider()..tryRestoreSession()),
        ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
        ChangeNotifierProvider(create: (_) => AdminFinanceProvider()),
        ChangeNotifierProvider(create: (_) => AdminKycProvider()),
        ChangeNotifierProvider(create: (_) => AdminSupportProvider()),
      ],
      child: MaterialApp(
        title: 'Lido Lakay - Admin Web',
        debugShowCheckedModeBanner: false,
        theme: AdminTheme.theme,
        home: Consumer<AdminAuthProvider>(
          builder: (context, auth, _) {
            return auth.isAuthenticated ? const AdminShellScreen() : const AdminLoginScreen();
          },
        ),
      ),
    );
  }
}