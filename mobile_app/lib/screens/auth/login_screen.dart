import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../providers/auth_provider.dart';
import '../home/lobby_screen.dart';
import 'register_screen.dart';
import 'verify_email_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePwd = true;
  bool _loading = false;

  Future<void> _submitLogin() async {
    final identifier = _identifierCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (identifier.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Antre imèl oswa non itilizatè ou ak modpas ou')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final res = await ApiClient().dio.post('/auth/login-password', data: {
        'identifier': identifier,
        'password': password,
      });

      final data = res.data['data'];
      await SecureStorageService.saveTokens(
        accessToken: data['token'].toString(),
        refreshToken: data['refreshToken'].toString(),
      );

      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile();
      if (!mounted) return;

      final needsVerify = data['requiresEmailVerification'] == true;
      final userEmail = data['user']?['email']?.toString() ?? identifier;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => needsVerify ? VerifyEmailScreen(email: userEmail) : const LobbyScreen(),
        ),
        (_) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiClient.extractError(e))),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B46C8), Color(0xFF03175E)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                const Icon(Icons.lock_open_rounded, size: 64, color: Color(0xFFFFD11A)),
                const SizedBox(height: 14),
                const Text(
                  'Konekte sou LidoLakay',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFFFFD11A)),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Antre adrès imèl ou oswa non itilizatè ou ak modpas ou',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _identifierCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Imèl oswa Non Itilizatè (@username)',
                    labelStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.person_outline, color: Color(0xFFFFD11A)),
                    filled: true,
                    fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePwd,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Modpas',
                    labelStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFFFFD11A)),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePwd ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                      onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC815),
                    foregroundColor: const Color(0xFF061E63),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: _loading ? null : _submitLogin,
                  child: _loading
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Konekte Kounye a', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
                  },
                  child: const Text(
                    'Ou poko gen kont? Kreye yon kont',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}