import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';

class FriendsListScreen extends StatefulWidget {
  const FriendsListScreen({super.key});

  @override
  State<FriendsListScreen> createState() => _FriendsListScreenState();
}

class _FriendsListScreenState extends State<FriendsListScreen> {
  List<dynamic> _friends = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient().dio.get('/community/messages');
      if (!mounted) return;
      final msgs = (res.data['data'] as List<dynamic>? ?? []);
      final myId = context.read<AuthProvider>().user?.id ?? '';
      final seen = <String>{};
      final list = <Map<String, dynamic>>[];

      for (final raw in msgs) {
        final m = raw as Map<String, dynamic>;
        final u = (m['user'] as Map<String, dynamic>?) ?? {};
        final uid = u['id']?.toString() ?? '';
        if (uid.isEmpty || uid == myId || seen.contains(uid)) continue;
        seen.add(uid);
        list.add(u);
      }

      if (mounted) {
        setState(() {
          _friends = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final refCode = context.watch<AuthProvider>().user?.referralCode ?? '';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D6EFD), Color(0xFF063DB5), Color(0xFF031A66)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.maybePop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                          ),
                          border: Border.all(color: const Color(0xFFFFF59D), width: 2),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF06237A), size: 22),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF082D86)]),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                      ),
                      child: const Text(
                        'Zanmi Mwen Yo',
                        style: TextStyle(color: Color(0xFFFFE047), fontSize: 17, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF082D86),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                      ),
                      child: const Icon(Icons.people_alt_rounded, color: Color(0xFFFFD11A), size: 24),
                    ),
                  ],
                ),
              ),
              if (refCode.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF041957)]),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFD11A), size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Kòd Parennaj Ou pou Envite Zanmi',
                                style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                refCode,
                                style: const TextStyle(color: Color(0xFFFFE047), fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: refCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(backgroundColor: Color(0xFF1DB954), content: Text('Kòd parennaj kopye!')),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)]),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Text(
                              'Kopye',
                              style: TextStyle(color: Color(0xFF061E63), fontWeight: FontWeight.w900, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)))
                    : RefreshIndicator(
                        onRefresh: _loadFriends,
                        child: _friends.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(24),
                                children: [
                                  const SizedBox(height: 50),
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF041957).withValues(alpha: 0.88),
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                                    ),
                                    child: const Column(
                                      children: [
                                        Icon(Icons.people_outline_rounded, color: Color(0xFFFFD11A), size: 46),
                                        SizedBox(height: 10),
                                        Text(
                                          'Lis zanmi ou poko gen jwè',
                                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                                        ),
                                        SizedBox(height: 6),
                                        Text(
                                          'Pataje kòd parennaj ou a oswa dyaloge nan Fowòm nan pou jwenn lòt jwè Lido Lakay.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(color: Colors.white70, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                                itemCount: _friends.length,
                                itemBuilder: (_, idx) {
                                  final u = _friends[idx] as Map<String, dynamic>;
                                  final name = (u['fullName']?.toString().trim().isNotEmpty ?? false)
                                      ? u['fullName'].toString().trim()
                                      : '@';
                                  final avatarUrl = AppConstants.resolveMediaUrl(u['avatarUrl']?.toString());

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF041957)]),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFF64B5F6), width: 1.6),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                                          ),
                                          child: ClipOval(
                                            child: avatarUrl.isNotEmpty
                                                ? Image.network(
                                                    avatarUrl,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) => const _FriendAvatarFallback(),
                                                  )
                                                : const _FriendAvatarFallback(),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                                              ),
                                              const SizedBox(height: 2),
                                              const Text(
                                                '@',
                                                style: TextStyle(color: Colors.white70, fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendAvatarFallback extends StatelessWidget {
  const _FriendAvatarFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF1565C0),
      child: Center(
        child: Icon(Icons.person_rounded, color: Colors.white, size: 22),
      ),
    );
  }
}