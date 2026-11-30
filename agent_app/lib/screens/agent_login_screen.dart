import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/firebase_agent_service.dart';

class AgentLoginScreen extends StatefulWidget {
  final VoidCallback onLoggedIn;
  final VoidCallback? onReplayIntro;

  const AgentLoginScreen({
    super.key,
    required this.onLoggedIn,
    this.onReplayIntro,
  });

  @override
  State<AgentLoginScreen> createState() => _AgentLoginScreenState();
}

class _AgentLoginScreenState extends State<AgentLoginScreen> {
  final TextEditingController _identifierCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSavedIdentifier();
  }

  Future<void> _loadSavedIdentifier() async {
    final prefs = await SharedPreferences.getInstance();
    final savedRemember = prefs.getBool('agent_remember_me') ?? true;
    final savedUser = prefs.getString('agent_identifier') ?? '';
    if (!mounted) return;
    setState(() {
      _rememberMe = savedRemember;
      if (savedRemember && savedUser.isNotEmpty) {
        _identifierCtrl.text = savedUser;
      }
    });
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    final identifier = _identifierCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (identifier.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Antre non itilizatè / kòd ajan ak modpas ou.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final agent = await FirebaseAgentService.instance.findAgentForLogin(
        identifier: identifier,
        password: password,
      );

      if (agent == null) {
        if (!mounted) return;
        setState(() => _errorMessage = 'Non itilizatè, kòd oswa modpas pa kòrèk.');
        return;
      }

      final status = (agent['status'] ?? 'APWOUVE').toString().toUpperCase();
      if (status != 'APWOUVE') {
        if (!mounted) return;
        setState(() => _errorMessage = 'Kont ajan ou an poko apwouve ($status).');
        return;
      }

      final docId = (agent['docId'] ?? '').toString();
      final agentCode = (agent['code'] ?? '').toString();
      final agentName = (agent['name'] ?? '').toString();
      final agentTier = (agent['tier'] ?? 'BRONZE').toString();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('agent_auth_token', docId.isNotEmpty ? docId : agentCode);
      await prefs.setString('agent_doc_id', docId);
      await prefs.setBool('agent_remember_me', _rememberMe);
      if (_rememberMe) {
        await prefs.setString('agent_identifier', identifier);
      } else {
        await prefs.remove('agent_identifier');
      }
      if (agentCode.isNotEmpty) {
        await prefs.setString('agent_code', agentCode);
      }
      if (agentName.isNotEmpty) {
        await prefs.setString('agent_display_name', agentName);
      }
      await prefs.setString('agent_tier', agentTier);

      if (docId.isNotEmpty) {
        await FirebaseAgentService.instance.updateAgentLastLogin(docId);
      }

      if (!mounted) return;
      widget.onLoggedIn();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Enposib konekte ak sèvè a kounye a: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showForgotPasswordDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0E2A6E),
        title: const Text('Modpas bliye ?'),
        content: const Text(
          'Kontakte administrasyon Lido Lakay pou reyinisyalize aksè kont ajan otorize w la.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK', style: TextStyle(color: Color(0xFFFFD426))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final topSpacer = screenHeight < 740 ? 6.0 : 14.0;
    final replayAction = widget.onReplayIntro;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A6DFF),
              Color(0xFF06236B),
              Color(0xFF03123A),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            onPressed: replayAction,
                            icon: const Icon(Icons.info_outline, color: Colors.white70),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: topSpacer),
                          Center(
                            child: Container(
                              width: 132,
                              height: 132,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(color: const Color(0xFFFFD426), width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.48),
                                    blurRadius: 16,
                                    offset: const Offset(0, 7),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(25),
                                child: Image.asset(
                                  'assets/images/app_icon.jpg',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF1D7BFF), Color(0xFF0839A6)],
                              ),
                              borderRadius: BorderRadius.circular(36),
                              border: Border.all(color: const Color(0xFFFFD426), width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Byenvini ',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  Text(
                                    'Ajan',
                                    style: TextStyle(
                                      color: Color(0xFFFFD426),
                                      fontSize: 30,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Konekte ak kont ou pou kontinye',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F6FB),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: const Color(0xFF7FA8FF), width: 1.5),
                            ),
                            child: TextField(
                              controller: _identifierCtrl,
                              style: const TextStyle(color: Color(0xFF1E293B), fontSize: 15),
                              decoration: const InputDecoration(
                                hintText: 'Non itilizatè / Kòd ajan',
                                hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 15),
                                prefixIcon: Icon(Icons.person, color: Color(0xFF0C47C7)),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F6FB),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: const Color(0xFF7FA8FF), width: 1.5),
                            ),
                            child: TextField(
                              controller: _passwordCtrl,
                              obscureText: _obscurePassword,
                              style: const TextStyle(color: Color(0xFF1E293B), fontSize: 15),
                              decoration: InputDecoration(
                                hintText: 'Modpas ou',
                                hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 15),
                                prefixIcon: const Icon(Icons.lock, color: Color(0xFF0C47C7)),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                  icon: Icon(
                                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                    color: const Color(0xFF0C47C7),
                                  ),
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                onTap: () => setState(() => _rememberMe = !_rememberMe),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: _rememberMe ? const Color(0xFFFFC107) : Colors.white,
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(color: const Color(0xFFFFC107), width: 1.5),
                                      ),
                                      child: _rememberMe
                                          ? const Icon(Icons.check, size: 16, color: Color(0xFF071A4A))
                                          : null,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Sonje mwen',
                                      style: TextStyle(color: Colors.white, fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: _showForgotPasswordDialog,
                                child: const Text(
                                  'Modpas bliye ?',
                                  style: TextStyle(
                                    color: Color(0xFFFFD426),
                                    fontSize: 14,
                                    decoration: TextDecoration.underline,
                                    decorationColor: Color(0xFFFFD426),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 13),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Container(
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFFFE047), Color(0xFFF5A600)],
                              ),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(30),
                                onTap: _loading ? null : _submitLogin,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 18),
                                  child: _loading
                                      ? const Center(
                                          child: SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: Color(0xFF071A4A),
                                            ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const Expanded(
                                              child: Text(
                                                'Konekte',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: Color(0xFF071A4A),
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w900,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              width: 34,
                                              height: 34,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF0A39A8),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.arrow_forward,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 14, bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.verified_user, color: Color(0xFFFFD426), size: 32),
                            SizedBox(width: 10),
                            SizedBox(
                              height: 30,
                              child: VerticalDivider(color: Colors.white38, thickness: 1),
                            ),
                            SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sekirite garanti',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Done ou yo an sekirite avèk nou',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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