import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import 'register_screen.dart';

class OtpVerifyScreen extends StatefulWidget {
  final String phone;
  final String smsProvider;
  final String? devOtp;

  const OtpVerifyScreen({
    super.key,
    required this.phone,
    this.smsProvider = 'FIREBASE',
    this.devOtp,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  Timer? _resendTimer;
  int _secondsRemaining = 60;

  late String _activeProvider;
  String? _currentDevOtp;
  String? _firebaseVerificationId;
  int? _firebaseResendToken;
  bool _sendingFirebaseSms = false;
  bool _verifyingFirebase = false;

  @override
  void initState() {
    super.initState();
    _activeProvider = widget.smsProvider;
    _currentDevOtp = widget.devOtp;
    _startCountdown();

    if (_activeProvider == 'FIREBASE') {
      _sendFirebaseSms();
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _sendFirebaseSms() async {
    setState(() => _sendingFirebaseSms = true);
    try {
      await fb_auth.FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: widget.phone,
        forceResendingToken: _firebaseResendToken,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (fb_auth.PhoneAuthCredential credential) async {
          await _completeFirebaseCredential(credential);
        },
        verificationFailed: (fb_auth.FirebaseAuthException e) async {
          if (!mounted) {
            return;
          }
          setState(() => _sendingFirebaseSms = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Firebase SMS gen reta (${e.code}). N ap baskile sou sistèm SMS sekou a...'),
            ),
          );
          await _switchToBackendFallback();
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) {
            return;
          }
          setState(() {
            _firebaseVerificationId = verificationId;
            _firebaseResendToken = resendToken;
            _sendingFirebaseSms = false;
          });
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _firebaseVerificationId = verificationId;
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _sendingFirebaseSms = false);
        await _switchToBackendFallback();
      }
    }
  }

  Future<void> _switchToBackendFallback() async {
    final auth = context.read<AuthProvider>();
    final res = await auth.resendOtp(widget.phone);
    if (!mounted) {
      return;
    }
    if (res != null) {
      setState(() {
        _activeProvider = 'BACKEND';
        _currentDevOtp = res['devOtp']?.toString();
        for (final c in _controllers) {
          c.clear();
        }
      });
      _focusNodes[0].requestFocus();
      _startCountdown();
    }
  }

  Future<void> _completeFirebaseCredential(fb_auth.PhoneAuthCredential credential) async {
    if (_verifyingFirebase) {
      return;
    }
    setState(() => _verifyingFirebase = true);
    try {
      final userCred = await fb_auth.FirebaseAuth.instance.signInWithCredential(credential);
      final idToken = await userCred.user?.getIdToken();
      await fb_auth.FirebaseAuth.instance.signOut();

      if (idToken == null || !mounted) {
        setState(() => _verifyingFirebase = false);
        return;
      }

      final auth = context.read<AuthProvider>();
      final ok = await auth.verifyFirebasePhoneToken(widget.phone, idToken);
      if (!mounted) {
        return;
      }
      setState(() => _verifyingFirebase = false);

      if (ok) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => RegisterScreen(phone: widget.phone)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auth.error ?? 'Erè verifikasyon Firebase ak sèvè a')),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _verifyingFirebase = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kòd SMS la pa kòrèk oswa li ekspire')),
        );
      }
    }
  }

  String get _enteredCode => _controllers.map((c) => c.text.trim()).join();

  Future<void> _verifyCode() async {
    final code = _enteredCode;
    if (code.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Antre tout 6 chif kòd OTP a')),
      );
      return;
    }

    if (_activeProvider == 'FIREBASE') {
      if (_firebaseVerificationId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tann SMS la rive oswa klike sou Sèvi ak SMS Sekou')),
        );
        return;
      }
      final credential = fb_auth.PhoneAuthProvider.credential(
        verificationId: _firebaseVerificationId!,
        smsCode: code,
      );
      await _completeFirebaseCredential(credential);
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.verifyOtp(widget.phone, code);

    if (!mounted) {
      return;
    }

    if (ok) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => RegisterScreen(phone: widget.phone)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Kòd OTP a pa valid')),
      );
    }
  }

  Future<void> _resendCode() async {
    if (_secondsRemaining > 0) {
      return;
    }
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes[0].requestFocus();
    _startCountdown();

    if (_activeProvider == 'FIREBASE') {
      await _sendFirebaseSms();
      return;
    }

    final auth = context.read<AuthProvider>();
    final res = await auth.resendOtp(widget.phone);
    if (!mounted) {
      return;
    }
    if (res != null) {
      setState(() => _currentDevOtp = res['devOtp']?.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nouvo kòd OTP voye sou telefòn ou!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Pa ka revoye kòd la')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.isLoading || _sendingFirebaseSms || _verifyingFirebase;

    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasyon Telefòn (OTP)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            const Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: AppTheme.royalBlue,
                child: Icon(Icons.sms_outlined, size: 40, color: AppTheme.goldPrimary),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Konfime Nimewo Telefòn Ou',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Nou voye yon kòd verifikasyon 6 chif pa SMS sou\n${widget.phone}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
            ),
            if (_currentDevOtp != null && _currentDevOtp!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.ludoGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.ludoGreen),
                ),
                child: Text(
                  'Kòd Tès OTP: $_currentDevOtp',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.ludoGreen, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(6, (index) {
                return SizedBox(
                  width: 46,
                  child: TextField(
                    controller: _controllers[index],
                    focusNode: _focusNodes[index],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 1,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.goldPrimary),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (val) {
                      if (val.isNotEmpty && index < 5) {
                        _focusNodes[index + 1].requestFocus();
                      } else if (val.isEmpty && index > 0) {
                        _focusNodes[index - 1].requestFocus();
                      }
                      if (_enteredCode.length == 6) {
                        _verifyCode();
                      }
                    },
                  ),
                );
              }),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: busy ? null : _verifyCode,
              child: busy
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Verifye Kòd OTP a'),
            ),
            const SizedBox(height: 14),
            Center(
              child: TextButton(
                onPressed: _secondsRemaining == 0 && !busy ? _resendCode : null,
                child: Text(
                  _secondsRemaining > 0
                      ? 'Revoye kòd la nan ${_secondsRemaining}s'
                      : 'Ou pa resevwa kòd la? Revoye l',
                  style: TextStyle(
                    color: _secondsRemaining == 0 ? AppTheme.goldPrimary : Colors.white54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (_activeProvider == 'FIREBASE')
              Center(
                child: TextButton(
                  onPressed: busy ? null : _switchToBackendFallback,
                  child: const Text(
                    'SMS Firebase pa rive? Eseye ak SMS Sekou a',
                    style: TextStyle(color: Colors.white60, fontSize: 12, decoration: TextDecoration.underline),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}