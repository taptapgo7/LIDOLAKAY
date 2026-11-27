import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../providers/auth_provider.dart';
import '../home/lobby_screen.dart';
import '../onboarding/welcome_auth_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  const VerifyEmailScreen({super.key, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _codeCtrl = TextEditingController();
  bool _verifying = false;
  bool _resending = false;

  Future<void> _verifyCode() async {
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Antre kòd 6 chif ou resevwa nan imèl ou a')),
      );
      return;
    }

    setState(() => _verifying = true);
    try {
      await ApiClient().dio.post('/auth/verify-email', data: {'code': code});
      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LobbyScreen()),
        (_) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
      }
    }
    if (mounted) setState(() => _verifying = false);
  }

  Future<void> _resendCode() async {
    setState(() => _resending = true);
    try {
      await ApiClient().dio.post('/auth/resend-email-code');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nouvo kòd verifikasyon voye sou ${widget.email}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
      }
    }
    if (mounted) setState(() => _resending = false);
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.mark_email_unread_rounded, size: 68, color: Color(0xFFFFD11A)),
                      const SizedBox(height: 14),
                      const Text(
                        'Valide Adrès Imèl Ou',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFFFFD11A)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Nou voye yon kòd verifikasyon 6 chif sou:\n${widget.email}\nValide li anvan ou kòmanse jwe.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.4),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _codeCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFFD11A),
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 8,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '000000',
                          hintStyle: const TextStyle(color: Colors.white24),
                          filled: true,
                          fillColor: const Color(0xFF041957),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFC815),
                          foregroundColor: const Color(0xFF061E63),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        ),
                        onPressed: _verifying ? null : _verifyCode,
                        child: _verifying
                            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Konfime Imèl Mwen & Jwe', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _resending ? null : _resendCode,
                        child: Text(
                          _resending ? 'Ap voye...' : 'Ou poko resevwa kòd la? Revoye kòd la',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFFFD11A), fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await SecureStorageService.clearTokens();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const WelcomeAuthScreen()),
                            (_) => false,
                          );
                        },
                        child: const Text('Chanje Kont / Retounen', style: TextStyle(color: Colors.white60)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}