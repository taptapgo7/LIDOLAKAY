import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage_service.dart';
import '../home/lobby_screen.dart';
import '../onboarding/welcome_auth_screen.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String _enteredPin = '';
  bool _verifying = false;
  String? _errorMsg;

  Future<void> _onDigitTap(String digit) async {
    if (_verifying || _enteredPin.length >= 4) return;
    setState(() {
      _enteredPin += digit;
      _errorMsg = null;
    });

    if (_enteredPin.length == 4) {
      setState(() => _verifying = true);
      final localPin = await SecureStorageService.getAppLockPin();
      if (localPin != null && localPin == _enteredPin) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LobbyScreen()));
        return;
      }

      try {
        await ApiClient().dio.post('/auth/verify-pin', data: {'pin': _enteredPin});
        await SecureStorageService.saveAppLockPin(_enteredPin);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LobbyScreen()));
      } catch (_) {
        if (mounted) {
          setState(() {
            _enteredPin = '';
            _verifying = false;
            _errorMsg = 'Kòd PIN nan pa kòrèk. Eseye ankò.';
          });
        }
      }
    }
  }

  void _onBackspace() {
    if (_enteredPin.isNotEmpty && !_verifying) {
      setState(() => _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1));
    }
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_person_rounded, size: 58, color: Color(0xFFFFD11A)),
              const SizedBox(height: 12),
              const Text(
                'Aplikasyon an Klete',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const SizedBox(height: 6),
              const Text(
                'Antre kòd PIN 4 chif ou pou louvri LidoLakay',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final filled = i < _enteredPin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? const Color(0xFFFFD11A) : Colors.transparent,
                      border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                    ),
                  );
                }),
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 14),
                Text(_errorMsg!, style: const TextStyle(color: Color(0xFFFF6B6B), fontWeight: FontWeight.bold)),
              ],
              const SizedBox(height: 28),
              ...[['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']].map((row) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: row.map((d) => _numKey(d)).toList(),
                  ),
                );
              }),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(width: 84),
                    _numKey('0'),
                    SizedBox(
                      width: 84,
                      child: IconButton(
                        onPressed: _onBackspace,
                        icon: const Icon(Icons.backspace_outlined, color: Colors.white, size: 28),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () async {
                  await SecureStorageService.clearTokens();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const WelcomeAuthScreen()),
                    (_) => false,
                  );
                },
                child: const Text('Dekonekte / Chanje Kont', style: TextStyle(color: Colors.white70)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numKey(String digit) {
    return GestureDetector(
      onTap: () => _onDigitTap(digit),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF062375),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Text(digit, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
      ),
    );
  }
}