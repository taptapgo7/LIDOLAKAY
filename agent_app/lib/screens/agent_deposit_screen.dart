import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_profile.dart';
import '../services/firebase_agent_service.dart';
import 'agent_deposit_amount_screen.dart';

class AgentDepositScreen extends StatefulWidget {
  final AgentProfile profile;

  const AgentDepositScreen({super.key, required this.profile});

  @override
  State<AgentDepositScreen> createState() => _AgentDepositScreenState();
}

class _AgentDepositScreenState extends State<AgentDepositScreen> {
  static const String _apiBaseUrl = 'https://lidolakay-backend-production.up.railway.app/api';

  final TextEditingController _usernameCtrl = TextEditingController();
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ),
  );

  bool _searching = false;
  String? _searchError;
  Map<String, dynamic>? _foundPlayer;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  String _resolveAvatarUrl(String? raw) {
    final v = (raw ?? '').trim();
    if (v.isEmpty) return '';
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    if (v.startsWith('/')) return '>';
    return '/>';
  }

  Future<String?> _getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('agent_backend_token') ??
        prefs.getString('admin_token') ??
        prefs.getString('agent_auth_token');
  }

  Future<Map<String, dynamic>?> _searchPlayerFromBackend(String cleanHandle) async {
    final token = await _getAuthToken();
    final headers = <String, dynamic>{
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer ',
    };

    try {
      final res = await _dio.get(
        '/agent/players/search',
        queryParameters: {'username': cleanHandle},
        options: Options(headers: headers),
      );
      final body = res.data;
      if (body is Map && body['data'] is Map) {
        final m = Map<String, dynamic>.from(body['data'] as Map);
        final u = (m['username'] ?? cleanHandle).toString().replaceAll('@', '').trim();
        final fullName = (m['fullName'] ?? m['name'] ?? u).toString().trim();
        final avatar = _resolveAvatarUrl((m['avatarUrl'] ?? m['avatar'] ?? m['photoUrl'])?.toString());
        return {
          'id': (m['id'] ?? '').toString(),
          'name': fullName.isEmpty ? cleanHandle : fullName,
          'cleanUsername': u.isEmpty ? cleanHandle : u,
          'photoUrl': avatar,
          'source': 'backend',
        };
      }
    } catch (_) {}

    return null;
  }

  Future<Map<String, dynamic>?> _searchPlayerFromFirestore(String cleanHandle) async {
    await FirebaseAgentService.instance.ensureInitialized();
    final db = FirebaseFirestore.instance;

    final lookupSet = <String>{}.toSet();
    void addLookup(String val) {
      final v = val.trim();
      if (v.isEmpty) return;
      lookupSet.add(v);
      lookupSet.add(v.startsWith('@') ? v.substring(1) : '@>');
    }

    addLookup(cleanHandle);
    addLookup(cleanHandle.toUpperCase());
    if (cleanHandle.isNotEmpty) {
      final cap = cleanHandle.length == 1
          ? cleanHandle.toUpperCase()
          : '${cleanHandle[0].toUpperCase()}${cleanHandle.substring(1)}';
      addLookup(cap);
    }
    final lookupList = lookupSet.toList();

    const collections = ['users', 'players', 'profiles', 'lido_players', 'game_users'];
    const fields = ['username', 'handle', 'playerUsername', 'tag', 'pseudo'];

    for (final col in collections) {
      final colRef = db.collection(col);
      for (final docKey in [cleanHandle, '@', cleanHandle.toUpperCase()]) {
        final directSnap = await colRef.doc(docKey).get();
        if (directSnap.exists && directSnap.data() != null) {
          final m = Map<String, dynamic>.from(directSnap.data()!);
          final u = (m['username'] ?? m['handle'] ?? cleanHandle).toString().replaceAll('@', '').trim();
          final fullName = (m['fullName'] ?? m['name'] ?? m['displayName'] ?? u).toString().trim();
          final avatar = _resolveAvatarUrl((m['avatarUrl'] ?? m['photoUrl'] ?? m['photo'])?.toString());
          return {
            'id': directSnap.id,
            'name': fullName.isEmpty ? cleanHandle : fullName,
            'cleanUsername': u.isEmpty ? cleanHandle : u,
            'photoUrl': avatar,
            'source': 'firestore',
          };
        }
      }

      for (final field in fields) {
        final snap = await colRef.where(field, whereIn: lookupList).limit(1).get();
        if (snap.docs.isNotEmpty) {
          final dDoc = snap.docs.first;
          final m = Map<String, dynamic>.from(dDoc.data());
          final u = (m['username'] ?? m['handle'] ?? cleanHandle).toString().replaceAll('@', '').trim();
          final fullName = (m['fullName'] ?? m['name'] ?? m['displayName'] ?? u).toString().trim();
          final avatar = _resolveAvatarUrl((m['avatarUrl'] ?? m['photoUrl'] ?? m['photo'])?.toString());
          return {
            'id': dDoc.id,
            'name': fullName.isEmpty ? cleanHandle : fullName,
            'cleanUsername': u.isEmpty ? cleanHandle : u,
            'photoUrl': avatar,
            'source': 'firestore',
          };
        }
      }
    }

    return null;
  }

  Future<void> _searchPlayer() async {
    final raw = _usernameCtrl.text.trim();
    final cleanHandle = raw.startsWith('@')
        ? raw.substring(1).trim().toLowerCase()
        : raw.toLowerCase();

    if (cleanHandle.isEmpty) {
      setState(() {
        _searchError = 'Yo pa jwenn jwe a. Antre @username li dabò.';
        _foundPlayer = null;
      });
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
      _foundPlayer = null;
    });

    try {
      Map<String, dynamic>? resolved = await _searchPlayerFromBackend(cleanHandle);
      resolved ??= await _searchPlayerFromFirestore(cleanHandle);

      if (!mounted) return;

      if (resolved == null) {
        setState(() {
          _searchError = 'Yo pa jwenn jwe a (@).';
          _foundPlayer = null;
        });
        return;
      }

      setState(() {
        _foundPlayer = resolved;
        _searchError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = 'Yo pa jwenn jwe a ($e).';
      });
    } finally {
      if (mounted) {
        setState(() => _searching = false);
      }
    }
  }

  void _openDepositAmountForPlayer(Map<String, dynamic> player) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AgentDepositAmountScreen(
          profile: widget.profile,
          player: player,
        ),
      ),
    );
  }

  Widget _buildPlayerFoundCard(Map<String, dynamic> player) {
    final fullName = (player['name'] ?? player['cleanUsername'] ?? 'Jwè').toString().trim();
    final uName = (player['cleanUsername'] ?? '').toString().trim();
    final displayHandle = uName.startsWith('@') ? uName : '@';
    final photoUrl = (player['photoUrl'] ?? '').toString().trim();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A6DFF), Color(0xFF06236B)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD426), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openDepositAmountForPlayer(player),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFFD426), width: 2.2),
                  ),
                  child: ClipOval(
                    child: photoUrl.isNotEmpty
                        ? Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Image.asset(
                              'assets/images/app_icon.jpg',
                              fit: BoxFit.cover,
                            ),
                          )
                        : Image.asset('assets/images/app_icon.jpg', fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        displayHandle,
                        style: const TextStyle(
                          color: Color(0xFFFFD426),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'DEPOZE',
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right, color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 24),
                    ),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFD426), width: 2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset('assets/images/app_icon.jpg', fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lido Lakay',
                            style: TextStyle(
                              color: Color(0xFFFFD426),
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              height: 1.05,
                            ),
                          ),
                          Text(
                            'Agent',
                            style: TextStyle(
                              color: Color(0xFFFFD426),
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              height: 1.05,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.home, color: Colors.white, size: 28),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0B48C9), Color(0xFF05246E)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFF60A5FA), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 68,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFFD426), width: 1.5),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet,
                          color: Color(0xFFFFD426),
                          size: 34,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'Depo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                                height: 1.05,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Ajoute lajan nan kont ou\nak fasilite !',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFFFD426),
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                fontStyle: FontStyle.italic,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFFFD426), width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.person, color: Color(0xFF0A39A8), size: 28),
                          SizedBox(width: 8),
                          SizedBox(
                            height: 24,
                            child: VerticalDivider(color: Colors.black26, thickness: 1.2),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Antre @username jwe a.',
                              style: TextStyle(
                                color: Color(0xFF06236B),
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F6FB),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
                              ),
                              child: TextField(
                                controller: _usernameCtrl,
                                onSubmitted: (_) => _searchPlayer(),
                                style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15),
                                decoration: const InputDecoration(
                                  hintText: 'Antre @username...',
                                  hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 14.5),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2563EB), Color(0xFF06236B)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: const Color(0xFFFFD426), width: 1.5),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(24),
                                onTap: _searching ? null : _searchPlayer,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_searching)
                                        const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      else
                                        const Icon(Icons.search, color: Colors.white, size: 20),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Chache',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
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
                    ],
                  ),
                ),
                if (_searchError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _searchError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFF8A80),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (_foundPlayer != null) _buildPlayerFoundCard(_foundPlayer!),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCE7FB),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info, color: Color(0xFF1A6DFF), size: 36),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Konsèy :',
                              style: TextStyle(
                                color: Color(0xFF0A39A8),
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Antre non itilizatè a egzakteman\nepi peze bouton Chache a.',
                              style: TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 68,
                      height: 76,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1D7BFF), Color(0xFF05246E)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFFD426), width: 2),
                      ),
                      child: const Icon(Icons.lock, color: Colors.white, size: 34),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Icon(Icons.bolt, color: Color(0xFFFFD426), size: 28),
                                Text(
                                  'Transaksyon\nRapid',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 44, child: VerticalDivider(color: Colors.white30)),
                          Expanded(
                            child: Column(
                              children: [
                                Icon(Icons.verified_user, color: Color(0xFFFFD426), size: 28),
                                Text(
                                  'Sekirite\nGaranti',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 44, child: VerticalDivider(color: Colors.white30)),
                          Expanded(
                            child: Column(
                              children: [
                                Icon(Icons.handshake, color: Color(0xFFFFD426), size: 28),
                                Text(
                                  'Sipò\n24/7',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Lido Lakay... ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    Text(
                      'Pi pre w toujou !',
                      style: TextStyle(
                        color: Color(0xFFFFD426),
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
