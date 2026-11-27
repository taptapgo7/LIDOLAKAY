import '../../core/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'daily_bonus_screen.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../events/prizes_feed_screen.dart';
import '../profile/player_stats_screen.dart';
import '../support/support_hub_screen.dart';
import '../game/ludo_board_screen.dart';
import '../profile/profile_screen.dart';
import '../referral/share_friends_screen.dart';
import '../wallet/deposit_screen.dart';
import '../wallet/wallet_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  int _navIndex = 0;
  int _unreadNotifs = 0;
  List<dynamic> _notifications = [];
  bool _loadingAction = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAllRealData();
    });
  }

  Future<void> _refreshAllRealData() async {
    if (!mounted) return;
    await Future.wait([
      context.read<WalletProvider>().fetchWallet(),
      context.read<AuthProvider>().refreshProfile(),
      _fetchNotifications(),
    ]);
  }

  Future<void> _fetchNotifications() async {
    try {
      final res = await ApiClient().dio.get('/notifications');
      final list = (res.data['data'] as List<dynamic>? ?? []);
      if (mounted) {
        setState(() {
          _notifications = list;
          _unreadNotifs = list.where((n) => n['isRead'] == false).length;
        });
      }
    } catch (_) {}
  }

  Future<void> _startMatch({required int maxPlayers, required double stakeAmount}) async {
    setState(() => _loadingAction = true);
    try {
      final res = await ApiClient().dio.post('/matches/create', data: {
        'stakeAmount': stakeAmount,
        'maxPlayers': maxPlayers,
      });
      final match = res.data['data'];
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LudoBoardScreen(roomCode: match['roomCode'].toString()),
        ),
      ).then((_) => _refreshAllRealData());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
      }
    }
    if (mounted) setState(() => _loadingAction = false);
  }

  Future<void> _joinRoomByCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Antre yon kòd chanm valid')));
      return;
    }
    setState(() => _loadingAction = true);
    try {
      final res = await ApiClient().dio.post('/matches/join/$code', data: {'roomCode': code});
      final match = res.data['data'];
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LudoBoardScreen(roomCode: match['roomCode'].toString()),
        ),
      ).then((_) => _refreshAllRealData());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
      }
    }
    if (mounted) setState(() => _loadingAction = false);
  }

  Future<void> _openMatchConfigSheet({required bool isFriendRoom}) async {
    int selectedPlayers = 2;
    double selectedStake = 0;
    final codeCtrl = TextEditingController();
    final stakes = [0.0, 50.0, 100.0, 250.0, 500.0, 1000.0, 2500.0, 5000.0];

    List<dynamic> openMatches = [];
    try {
      final openRes = await ApiClient().dio.get('/matches/open');
      openMatches = (openRes.data['data'] as List<dynamic>? ?? []);
    } catch (_) {}

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF071B54),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isFriendRoom ? 'Jwe ak Zanmi (Chanm Prive)' : 'Konfigire Tab Lido a',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFFFD11A)),
              ),
              const SizedBox(height: 14),
              if (isFriendRoom) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          hintText: 'Kòd Chanm Zanmi w (ex: LIDO42)',
                          hintStyle: const TextStyle(color: Colors.white54),
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF28C745),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _joinRoomByCode(codeCtrl.text);
                      },
                      child: const Text('Antre', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const Divider(height: 28, color: Colors.white24),
                const Text('Oswa kreye yon nouvo chanm pou envite zanmi w:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 10),
              ],
              if (!isFriendRoom && openMatches.isNotEmpty) ...[
                const Text(
                  'Tab ki Ouvè Kounye a (Klike pou Antre):',
                  style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w900, fontSize: 13),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: openMatches.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final m = openMatches[i] as Map<String, dynamic>;
                      final code = m['roomCode']?.toString() ?? '';
                      final stake = double.tryParse(m['betAmount']?.toString() ?? '0') ?? 0;
                      final players = (m['players'] as List<dynamic>? ?? []);
                      final hostName = players.isNotEmpty
                          ? (players.first['user']?['username']?.toString() ?? 'Jwè')
                          : 'Jwè';
                      final maxP = m['maxPlayers'] ?? 2;
                      return GestureDetector(
                        onTap: () {
                          Navigator.pop(ctx);
                          _joinRoomByCode(code);
                        },
                        child: Container(
                          width: 165,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E399E),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 1.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${stake == 0 ? 'GRATIS' : '${stake.toInt()} HTG'} • ${players.length}/$maxP',
                                style: const TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w900, fontSize: 12),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@$hostName (#$code)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 22, color: Colors.white24),
              ],
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('2 Jwè (1v1)', style: TextStyle(fontWeight: FontWeight.bold))),
                      selected: selectedPlayers == 2,
                      selectedColor: const Color(0xFFFFD11A),
                      labelStyle: TextStyle(color: selectedPlayers == 2 ? Colors.black : Colors.white),
                      onSelected: (_) => setSheetState(() => selectedPlayers = 2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('4 Jwè Konplè', style: TextStyle(fontWeight: FontWeight.bold))),
                      selected: selectedPlayers == 4,
                      selectedColor: const Color(0xFFFFD11A),
                      labelStyle: TextStyle(color: selectedPlayers == 4 ? Colors.black : Colors.white),
                      onSelected: (_) => setSheetState(() => selectedPlayers = 4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Chwazi Miz la (HTG):', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: stakes.map((s) {
                  final active = selectedStake == s;
                  return ChoiceChip(
                    label: Text(s == 0 ? 'Gratis (+XP)' : '${s.toInt()} HTG'),
                    selected: active,
                    selectedColor: const Color(0xFFFFD11A),
                    labelStyle: TextStyle(color: active ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                    onSelected: (_) => setSheetState(() => selectedStake = s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC815),
                  foregroundColor: const Color(0xFF061A52),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _startMatch(maxPlayers: selectedPlayers, stakeAmount: selectedStake);
                },
                child: const Text('Lanse Tab la Kounye a', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF071B54),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Notifikasyon Ofisyèl', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFFFD11A))),
            const SizedBox(height: 12),
            if (_notifications.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('Okenn nouvo notifikasyon pou kounye a.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
              )
            else
              SizedBox(
                height: 280,
                child: ListView.builder(
                  itemCount: _notifications.length,
                  itemBuilder: (_, i) {
                    final n = _notifications[i];
                    return ListTile(
                      leading: const Icon(Icons.notifications_active, color: Color(0xFFFFD11A)),
                      title: Text(n['title']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text(n['body']?.toString() ?? '', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final wp = context.watch<WalletProvider>();
    final balance = (wp.wallet?.balance ?? 0.0);

    final displayName = (user?.fullName.isNotEmpty ?? false) ? user!.fullName : (user?.username ?? 'Jwè Lido');
    final xp = user?.xp ?? 0;
    final totalGames = (user?.wins ?? 0) + (user?.losses ?? 0);
    final hasStarted = xp > 0 || totalGames > 0;
    final rawLevel = user?.level ?? 0;
    final level = hasStarted ? (rawLevel > 0 ? rawLevel : 1) : 0;
    final prevReq = level <= 1 ? 0 : (150 * (level - 1) + 50 * (level - 1) * (level - 1));
    final nextReq = level <= 0 ? 200 : (150 * level + 50 * level * level);
    final span = (nextReq - prevReq) > 0 ? (nextReq - prevReq) : 200;
    final xpProgress = hasStarted ? (((xp - prevReq).clamp(0, span)) / span).clamp(0.03, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFF041D6B),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0B46C8),
              Color(0xFF062A8E),
              Color(0xFF03175E),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                      child: Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 6)],
                        ),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFF1557E0),
                          backgroundImage: AppConstants.resolveMediaUrl(user?.avatarUrl).isNotEmpty
                              ? NetworkImage(AppConstants.resolveMediaUrl(user?.avatarUrl))
                              : null,
                          child: AppConstants.resolveMediaUrl(user?.avatarUrl).isEmpty
                              ? Text(
                                  displayName.substring(0, 1).toUpperCase(),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.workspace_premium, color: Color(0xFFFFD11A), size: 18),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Text(
                                level > 0 ? 'Nivo $level' : 'Poko gen nivo',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF03144A),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: xpProgress,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFA800)]),
                                        borderRadius: BorderRadius.circular(6),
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
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF041957).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(color: Color(0xFFFFC815), shape: BoxShape.circle),
                              child: const Icon(Icons.star, size: 14, color: Color(0xFF7A4900)),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              balance.toStringAsFixed(0),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DepositScreen())),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(color: Color(0xFF28C745), shape: BoxShape.circle),
                                child: const Icon(Icons.add, size: 16, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _openNotificationsSheet,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications, color: Colors.white, size: 28),
                          if (_unreadNotifs > 0)
                            Positioned(
                              right: -3,
                              top: -3,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: const BoxDecoration(color: Color(0xFFFF2A2A), shape: BoxShape.circle),
                                child: Text(
                                  '$_unreadNotifs',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshAllRealData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 185,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: 14,
                                top: 24,
                                child: Transform.rotate(
                                  angle: -0.25,
                                  child: _diceBadge(),
                                ),
                              ),
                              Positioned(
                                right: 14,
                                top: 18,
                                child: Transform.rotate(
                                  angle: 0.25,
                                  child: _diceBadge(redDots: true),
                                ),
                              ),
                              Positioned(
                                left: 6,
                                bottom: 18,
                                child: _pawnSculpt(const Color(0xFF0077FF)),
                              ),
                              Positioned(
                                right: 6,
                                bottom: 18,
                                child: _pawnSculpt(const Color(0xFF19B83A)),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: Image.asset(
                                      'assets/images/app_icon.jpg',
                                      height: 112,
                                      width: 112,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Image.asset(
                                        'assets/images/app_icon_padded.png',
                                        height: 112,
                                        width: 112,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFFFFDF3B), Color(0xFFFF9F00)]),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 6, offset: const Offset(0, 3))],
                                    ),
                                    child: const Text(
                                      'Jwe • Amize • Pataje',
                                      style: TextStyle(color: Color(0xFF071B54), fontWeight: FontWeight.w900, fontSize: 13),
                                    ),
                                  ),
                                  ],
                              ),
                            ],
                          ),
                        ),

                        GestureDetector(
                          onTap: _loadingAction ? null : () => _openMatchConfigSheet(isFriendRoom: false),
                          child: Container(
                            height: 64,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFFFEB57), Color(0xFFFFB300)],
                              ),
                              borderRadius: BorderRadius.circular(34),
                              border: Border.all(color: const Color(0xFFFFF59D), width: 2),
                              boxShadow: [
                                BoxShadow(color: const Color(0xFFFFC107).withValues(alpha: 0.6), blurRadius: 16, spreadRadius: 1),
                                BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 4)),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(color: Color(0xFF06257A), shape: BoxShape.circle),
                                  child: const Icon(Icons.play_arrow_rounded, color: Color(0xFFFFD11A), size: 28),
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Kòmanse Jwe',
                                  style: TextStyle(color: Color(0xFF061E63), fontSize: 22, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(width: 10),
                                const Icon(Icons.chevron_right_rounded, color: Color(0xFF061E63), size: 32),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(
                              child: _featureColorCard(
                                title: 'Jwe ak Zanmi',
                                subtitle: 'Kreye oswa rantre\nnan yon chanm',
                                colors: const [Color(0xFF199CFF), Color(0xFF0456D6)],
                                borderColor: const Color(0xFF66C2FF),
                                icon: Icons.group_add_rounded,
                                iconColor: const Color(0xFFFFDF3B),
                                onTap: () => _openMatchConfigSheet(isFriendRoom: true),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _featureColorCard(
                                title: 'Jwe sou Entènèt',
                                subtitle: 'Jwenn lòt jwè\nsou entènèt',
                                colors: const [Color(0xFF4BE02C), Color(0xFF139619)],
                                borderColor: const Color(0xFF9BFF7A),
                                icon: Icons.public_rounded,
                                iconColor: Colors.white,
                                onTap: () => _openMatchConfigSheet(isFriendRoom: false),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _featureColorCard(
                                title: 'Klasman',
                                subtitle: 'Gade pi bon jwè yo',
                                colors: const [Color(0xFFB336FF), Color(0xFF640EC9)],
                                borderColor: const Color(0xFFD98CFF),
                                icon: Icons.emoji_events_rounded,
                                iconColor: const Color(0xFFFFDF3B),
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyBonusScreen())),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _featureColorCard(
                                title: 'Pwofil mwen',
                                subtitle: 'Jesyon kont ou',
                                colors: const [Color(0xFFFF9C1A), Color(0xFFE05300)],
                                borderColor: const Color(0xFFFFCC70),
                                icon: Icons.manage_accounts_rounded,
                                iconColor: Colors.white,
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _featureColorCard(
                          title: 'Envite Zanmi',
                          subtitle: 'Pataje lyen w epi resevwa bonis',
                          colors: const [Color(0xFF00B8D4), Color(0xFF006064)],
                          borderColor: const Color(0xFF84FFFF),
                          icon: Icons.person_add_alt_1_rounded,
                          iconColor: const Color(0xFFFFDF3B),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShareFriendsScreen())),
                        ),
                        const SizedBox(height: 14),

                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0A32A3), Color(0xFF051863)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFFFC815), width: 1.5),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 4))],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE52521),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                                ),
                                child: const Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFDF3B), size: 34),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Bonis Chak Jou !',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Jwe chak jou pou w jwenn plis pyès!',
                                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyBonusScreen())),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [Color(0xFFFFE548), Color(0xFFFFA800)]),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    children: [
                                      Text('Aprann plis', style: TextStyle(color: Color(0xFF061E63), fontWeight: FontWeight.w900, fontSize: 11)),
                                      Icon(Icons.chevron_right, size: 16, color: Color(0xFF061E63)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                decoration: const BoxDecoration(
                  color: Color(0xFF031554),
                  border: Border(top: BorderSide(color: Colors.white12, width: 1)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _bottomNavItem(index: 0, icon: Icons.home_rounded, label: 'Kay', onTap: () => setState(() => _navIndex = 0)),
                      _bottomNavItem(
                        index: 1,
                        icon: Icons.bar_chart_rounded,
                        label: 'Statistik',
                        onTap: () {
                          setState(() => _navIndex = 1);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerStatsScreen())).then((_) {
                            if (mounted) setState(() => _navIndex = 0);
                          });
                        },
                      ),
                      _bottomNavItem(
                        index: 2,
                        icon: Icons.card_giftcard_rounded,
                        label: 'Prim',
                        onTap: () {
                          setState(() => _navIndex = 2);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const PrizesFeedScreen())).then((_) {
                            if (mounted) setState(() => _navIndex = 0);
                          });
                        },
                      ),
                      _bottomNavItem(
                        index: 3,
                        icon: Icons.headset_mic_rounded,
                        label: 'Sipò',
                        onTap: () {
                          setState(() => _navIndex = 3);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportHubScreen())).then((_) {
                            if (mounted) setState(() => _navIndex = 0);
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureColorCard({
    required String title,
    required String subtitle,
    required List<Color> colors,
    required Color borderColor,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 132,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 1.6),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 42, color: iconColor),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 20),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(color: Colors.white, fontSize: 10.5, height: 1.15),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavItem({
    required int index,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final active = _navIndex == index;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0A2E8A) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: active ? Border.all(color: const Color(0xFFFFD11A).withValues(alpha: 0.5)) : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? const Color(0xFFFFD11A) : Colors.white, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: active ? const Color(0xFFFFD11A) : Colors.white,
                fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _diceBadge({bool redDots = false}) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Center(
        child: Icon(Icons.casino_rounded, color: redDots ? const Color(0xFFE52521) : const Color(0xFF1A1A1A), size: 32),
      ),
    );
  }

  Widget _pawnSculpt(Color color) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.28),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(Icons.location_on_rounded, color: color, size: 28),
    );
  }
}