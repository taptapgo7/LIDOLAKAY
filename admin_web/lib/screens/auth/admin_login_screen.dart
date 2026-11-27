import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/admin_theme.dart';
import '../../providers/admin_auth_provider.dart';
import '../dashboard/admin_shell_screen.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _phoneController = TextEditingController(text: '+50900000000');
  final _pinController = TextEditingController();

  Future<void> _login() async {
    final auth = context.read<AdminAuthProvider>();
    final ok = await auth.login(_phoneController.text.trim(), _pinController.text.trim());
    if (!mounted) {
      return;
    }
    if (ok) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminShellScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Koneksyon refize')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AdminAuthProvider>();

    return Scaffold(
      body: Center(
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AdminTheme.cardNavy,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AdminTheme.goldPrimary, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AdminTheme.goldPrimary, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/images/app_icon.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.admin_panel_settings,
                        size: 64,
                        color: AdminTheme.goldPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'LIDO LAKAY ADMIN',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AdminTheme.goldPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'Konekte ak kont administratè w la',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: 'Nimewo Telefòn Admin',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _pinController,
                obscureText: true,
                onSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  labelText: 'Kòd PIN Admin',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: auth.isLoading ? null : _login,
                child: auth.isLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Aksede nan Panèl la'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}