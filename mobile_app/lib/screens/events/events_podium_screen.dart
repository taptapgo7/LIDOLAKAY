import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';

class EventsPodiumScreen extends StatefulWidget {
  final String? initialEventId;
  const EventsPodiumScreen({super.key, this.initialEventId});

  @override
  State<EventsPodiumScreen> createState() => _EventsPodiumScreenState();
}

class _EventsPodiumScreenState extends State<EventsPodiumScreen> {
  // 0 = Chanpyona Gold (7 kategori), 1 = Klasman Jeneral
  int _mainSection = 0;

  // Eta Chanpyona Gold
  List<dynamic> _championships = [];
  int _selectedChampIndex = 3; // Default sou Kategori 1,000 HTG (50k/35k/25k)
  int _champSubTab = 0; // 0 = Gwoup Mwen & Poul, 1 = Kalandriye 1v1, 2 = 32 Kalifye Gold
  Map<String, dynamic>? _boardData;
  bool _loadingChamp = true;
  bool _loadingBoard = false;
  bool _joiningChamp = false;

  // Eta Klasman Jeneral
  List<dynamic> _events = [];
  int _selectedEventIndex = 0;
  int _selectedTab = 0;
  bool _loadingEvents = true;

  @override
  void initState() {
    super.initState();
    _fetchChampionships();
    _fetchEvents();
  }

  String _buildDeviceFingerprint(String userId) {
    final platformName = kIsWeb ? 'web' : Platform.operatingSystem;
    final hostName = kIsWeb ? 'browser' : Platform.localHostname;
    return 'LLK-$platformName-$hostName-$userId';
  }

  Future<void> _fetchChampionships() async {
    setState(() => _loadingChamp = true);
    try {
      final res = await ApiClient().dio.get('/championships');
      final list = (res.data['data'] as List<dynamic>? ?? []);
      if (mounted) {
        setState(() {
          _championships = list;
          if (_selectedChampIndex >= list.length) {
            _selectedChampIndex = list.isNotEmpty ? 0 : 0;
          }
          _loadingChamp = false;
        });
      }
      if (list.isNotEmpty) {
        await _fetchChampionshipBoard(list[_selectedChampIndex]['id'].toString());
      }
    } catch (_) {
      if (mounted) setState(() => _loadingChamp = false);
    }
  }

  Future<void> _fetchChampionshipBoard(String championshipId) async {
    setState(() => _loadingBoard = true);
    try {
      final res = await ApiClient().dio.get('/championships/$championshipId/board');
      if (mounted) {
        setState(() {
          _boardData = res.data['data'] as Map<String, dynamic>?;
          _loadingBoard = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingBoard = false);
    }
  }

  Future<void> _joinChampionship(String championshipId) async {
    if (_joiningChamp) return;
    final userId = context.read<AuthProvider>().user?.id ?? 'guest';
    setState(() => _joiningChamp = true);
    try {
      await ApiClient().dio.post(
        '/championships/$championshipId/join',
        data: {'deviceId': _buildDeviceFingerprint(userId)},
        options: Options(headers: {'X-Device-Id': _buildDeviceFingerprint(userId)}),
      );
      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile();
      await _fetchChampionships();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF1DB954),
          content: Text('Enskripsyon konfime! Ou plase nan gwoup ak poul ou.'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.red.shade800, content: Text(ApiClient.extractError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _joiningChamp = false);
    }
  }

  Future<void> _fetchEvents() async {
    setState(() => _loadingEvents = true);
    try {
      final res = await ApiClient().dio.get('/events');
      final list = (res.data['data'] as List<dynamic>? ?? []);
      int initIdx = 0;
      if (widget.initialEventId != null && list.isNotEmpty) {
        final found = list.indexWhere((e) => e['id']?.toString() == widget.initialEventId);
        if (found >= 0) initIdx = found;
      }
      if (mounted) {
        setState(() {
          _events = list;
          _selectedEventIndex = initIdx;
          _loadingEvents = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingEvents = false);
    }
  }

  Future<void> _joinEvent(String eventId) async {
    try {
      await ApiClient().dio.post('/events/$eventId/join');
      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile();
      await _fetchEvents();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ou enskri nan evènman an! Jwe pati yo pou w monte nan klasman an!')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
      }
    }
  }

  String _formatNumber(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(str[i]);
    }
    return buf.toString();
  }

  String _formatSchedule(String? iso) {
    if (iso == null || iso.isEmpty) return '7:00 PM';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '7:00 PM';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour12 = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$day/$month • $hour12:$min $ampm';
  }

  void _showChampionshipRulesModal(BuildContext context, Map<String, dynamic> champ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFFFD11A), width: 2.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.gavel_rounded, color: Color(0xFF0D47A1), size: 28),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Règ Ofisyèl Chanpyona Gold',
                style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _ruleBullet('Fòma Koup di Mond:', '160 patisipan divize an 10 gwoup de 16 jwè (4 poul de 4 ekip). Match 1v1 fèt chak jou nan lè fiks.'),
              _ruleBullet('Kalifikasyon Gold:', '3 premye nan chak gwoup + 2 meyè 4yèm plas fòme 32 Kalifye Ofisyèl Gran Chanpyona Gold la.'),
              _ruleBullet('Prim Nèt Gran Final la:', '1ye Plas: ${_formatNumber(champ['firstPrize'] ?? 0)} HTG • 2yèm Plas: ${_formatNumber(champ['secondPrize'] ?? 0)} HTG • 3yèm Plas: ${_formatNumber(champ['thirdPrize'] ?? 0)} HTG.'),
              _ruleBullet('Delè Rekoneksyon (3 Minit):', 'Si entènèt ou koupe pandan yon match, ou gen 3 minit (180 segonn) pou w retounen nan pati a.'),
              _ruleBullet('Rapèl & Lè Fiks:', 'Ou resevwa notifikasyon 30 minit ak 5 minit anvan match la. 5 minit reta apre lè fiks la bay fòfè otomatik.'),
              _ruleBullet('Sekirite Anti-Frod:', 'Yon sèl kont pa adrès IP ak pa aparèy otorize nan chak chanpyona.'),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFC815),
              foregroundColor: const Color(0xFF072166),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mwen Konprann', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _ruleBullet(String title, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Color(0xFF1E3A78), fontSize: 13, height: 1.3),
          children: [
            TextSpan(text: '• $title ', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF072166))),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }

  void _showMyPerformanceModal(BuildContext context, dynamic user, int myRank, num myPoints, String eventTitle) {
    final wins = user?.winsCount ?? 0;
    final losses = user?.lossesCount ?? 0;
    final total = wins + losses;
    final winRate = total > 0 ? ((wins / total) * 100).round() : 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF3F8FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFFFD11A), width: 2.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.bar_chart_rounded, color: Color(0xFF0D47A1), size: 28),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Detay Pèfòmans Mwen',
                style: TextStyle(color: Color(0xFF072166), fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              eventTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            _PerfStatRow(label: 'Pozisyon nan Klasman', value: myRank > 0 ? '#$myRank' : 'Poko klase'),
            _PerfStatRow(label: 'Pwen nan Klasman', value: '${_formatNumber(myPoints)} Pwen'),
            _PerfStatRow(label: 'Total Pati Jwe', value: '$total'),
            _PerfStatRow(label: 'Viktwa Ranpòte', value: '$wins'),
            _PerfStatRow(label: 'To Viktwa', value: '$winRate%'),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFC815),
              foregroundColor: const Color(0xFF072166),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final currentUser = auth.user;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D6EFD),
              Color(0xFF0648C7),
              Color(0xFF032888),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 1. BA ANLÈ: RETOUNEN JÒN, LOGO LIDOLAKAY NAN MITAN, KOUP LÒ ADWAT
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF06237A), size: 22),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1565C0), Color(0xFF082D86)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                              children: [
                                TextSpan(text: 'Lido', style: TextStyle(color: Color(0xFFFFD11A))),
                                TextSpan(text: 'Lakay', style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC815),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Jwe • Amize • Pataje',
                            style: TextStyle(
                              color: Color(0xFF06237A),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0D47A1).withValues(alpha: 0.55),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                      ),
                      child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD11A), size: 28),
                    ),
                  ],
                ),
              ),

              // 2. SWITCHER MÒD: CHANPYONA GOLD (7 KATEGORI) | KLASMAN JENERAL
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06237A),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _mainSection = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              gradient: _mainSection == 0
                                  ? const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)])
                                  : null,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.workspace_premium_rounded,
                                  size: 18,
                                  color: _mainSection == 0 ? const Color(0xFF06237A) : const Color(0xFFFFD11A),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Chanpyona Gold',
                                  style: TextStyle(
                                    color: _mainSection == 0 ? const Color(0xFF06237A) : Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _mainSection = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              gradient: _mainSection == 1
                                  ? const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)])
                                  : null,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.leaderboard_rounded,
                                  size: 18,
                                  color: _mainSection == 1 ? const Color(0xFF06237A) : const Color(0xFF90CAF9),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Klasman Jeneral',
                                  style: TextStyle(
                                    color: _mainSection == 1 ? const Color(0xFF06237A) : Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. KONTNI PRENSIPAL SELON MÒD LA
              Expanded(
                child: _mainSection == 0
                    ? _buildChampionshipGoldView(context, currentUser)
                    : _buildGeneralLeaderboardView(context, currentUser),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChampionshipGoldView(BuildContext context, dynamic currentUser) {
    if (_loadingChamp) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)));
    }
    if (_championships.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchChampionships,
        child: ListView(
          children: const [
            SizedBox(height: 80),
            Center(
              child: Text(
                'Poko gen Chanpyona Gold aktif.\nRale desann pou w aktyalize.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      );
    }

    final currentChamp = _championships[_selectedChampIndex] as Map<String, dynamic>;
    final myEntry = currentChamp['myEntry'] as Map<String, dynamic>?;
    final entryFee = (currentChamp['entryFee'] as num?) ?? 0;
    final firstPrize = (currentChamp['firstPrize'] as num?) ?? 0;
    final secondPrize = (currentChamp['secondPrize'] as num?) ?? 0;
    final thirdPrize = (currentChamp['thirdPrize'] as num?) ?? 0;
    final registeredCount = (currentChamp['registeredCount'] as num?)?.toInt() ?? 0;
    final maxParticipants = (currentChamp['maxParticipants'] as num?)?.toInt() ?? 160;

    final standings = (_boardData?['standings'] as List<dynamic>? ?? []);
    final matches = (_boardData?['matches'] as List<dynamic>? ?? []);
    final qualifiers = (_boardData?['goldQualifiers'] as List<dynamic>? ?? []);
    final groupNum = (_boardData?['groupNumber'] as num?)?.toInt() ?? (myEntry?['groupNumber'] as num?)?.toInt() ?? 1;

    return RefreshIndicator(
      onRefresh: _fetchChampionships,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          // A. SELEKTÈ ORIZONTAL 7 KATEGORI YO (250 HTG -> 2,500 HTG)
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _championships.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final item = _championships[idx] as Map<String, dynamic>;
                final fee = (item['entryFee'] as num?) ?? 0;
                final isSelected = idx == _selectedChampIndex;
                final isEnrolled = item['myEntry'] != null;

                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedChampIndex = idx);
                    _fetchChampionshipBoard(item['id'].toString());
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)])
                          : const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF06237A)]),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? const Color(0xFFFFF59D) : const Color(0xFF64B5F6),
                        width: isSelected ? 2.2 : 1.3,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isEnrolled) ...[
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: isSelected ? const Color(0xFF06237A) : const Color(0xFF4ADE80),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          '${_formatNumber(fee)} HTG',
                          style: TextStyle(
                            color: isSelected ? const Color(0xFF06237A) : Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // B. KAT EWO CHANPYONA GOLD + 3 PRIM NÈT YO (ZERO MANSYON KOMISYON)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0A389E), Color(0xFF1565C0), Color(0xFF051D66)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFD11A).withValues(alpha: 0.18),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                      ),
                      child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD11A), size: 32),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentChamp['title']?.toString() ?? 'Chanpyona Gold',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '10 Gwoup de 16 Jwè • Poul 4 Ekip • Match 1v1',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Règ Ofisyèl',
                      onPressed: () => _showChampionshipRulesModal(context, currentChamp),
                      icon: const Icon(Icons.info_outline_rounded, color: Color(0xFFFFE047), size: 26),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 3 PRIM NÈT GRAN FINAL GOLD LA
                Row(
                  children: [
                    Expanded(
                      child: _GoldPrizeCard(
                        medal: '1ye Plas',
                        amount: '${_formatNumber(firstPrize)} HTG',
                        colors: const [Color(0xFFFFF176), Color(0xFFFFCA28)],
                        borderColor: const Color(0xFFFFF9C4),
                        accentColor: const Color(0xFF7A4900),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _GoldPrizeCard(
                        medal: '2yèm Plas',
                        amount: '${_formatNumber(secondPrize)} HTG',
                        colors: const [Color(0xFFECEFF1), Color(0xFFB0BEC5)],
                        borderColor: Colors.white,
                        accentColor: const Color(0xFF263238),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _GoldPrizeCard(
                        medal: '3yèm Plas',
                        amount: '${_formatNumber(thirdPrize)} HTG',
                        colors: const [Color(0xFFFFCC80), Color(0xFFE69138)],
                        borderColor: const Color(0xFFFFE0B2),
                        accentColor: const Color(0xFF4E2600),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // BA PROGRESYON PATISIPAN + BOUTON ENSKRIPSYON
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$registeredCount / $maxParticipants Patisipan Enskri',
                            style: const TextStyle(color: Color(0xFFFFE047), fontSize: 12.5, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: maxParticipants > 0 ? (registeredCount / maxParticipants).clamp(0.0, 1.0) : 0,
                              minHeight: 8,
                              backgroundColor: const Color(0xFF04174D),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFFD11A)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (myEntry != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1DB954),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          'Gwoup ${myEntry['groupNumber']} • Poul ${myEntry['poolCode']}',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                      )
                    else
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFC815),
                          foregroundColor: const Color(0xFF06237A),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: _joiningChamp ? null : () => _joinChampionship(currentChamp['id'].toString()),
                        child: Text(
                          _joiningChamp ? 'Ap Enskri...' : 'Antre (${_formatNumber(entryFee)} HTG)',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // C. 3 SOU-ONGLÈT CHANPYONA GOLD: GWOUP MWEN & POUL | KALANDRIYE 1V1 | 32 KALIFYE GOLD
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFF07287A),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF64B5F6), width: 1.5),
            ),
            child: Row(
              children: [
                _LeaderboardTabBtn(
                  icon: Icons.groups_rounded,
                  label: 'Gwoup $groupNum & Poul',
                  selected: _champSubTab == 0,
                  onTap: () => setState(() => _champSubTab = 0),
                ),
                _LeaderboardTabBtn(
                  icon: Icons.calendar_month_rounded,
                  label: 'Kalandriye 1v1',
                  selected: _champSubTab == 1,
                  onTap: () => setState(() => _champSubTab = 1),
                ),
                _LeaderboardTabBtn(
                  icon: Icons.stars_rounded,
                  label: '32 Kalifye Gold',
                  selected: _champSubTab == 2,
                  onTap: () => setState(() => _champSubTab = 2),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // D. KONTNI SOU-ONGLÈT LA
          if (_loadingBoard)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A))),
            )
          else if (_champSubTab == 0)
            _buildGroupStandingsList(standings, groupNum)
          else if (_champSubTab == 1)
            _buildGroupMatchesList(matches, groupNum)
          else
            _buildGoldQualifiersPoster(qualifiers),
        ],
      ),
    );
  }

  Widget _buildGroupStandingsList(List<dynamic> standings, int groupNum) {
    if (standings.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF07287A).withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF64B5F6)),
        ),
        child: Text(
          'Gwoup $groupNum poko gen patisipan enskri.\nSe premye moun ki enskri pou w pran Poul A!',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
      );
    }

    return Column(
      children: List.generate(standings.length, (idx) {
        final item = standings[idx] as Map<String, dynamic>;
        final u = item['user'] as Map<String, dynamic>? ?? {};
        final name = (u['fullName']?.toString().isNotEmpty ?? false)
            ? u['fullName'].toString()
            : (u['username']?.toString() ?? 'Jwè LidoLakay');
        final poolCode = item['poolCode']?.toString() ?? 'A';
        final pts = (item['points'] as num?)?.toInt() ?? 0;
        final wins = (item['wins'] as num?)?.toInt() ?? 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _RankRowCard(
            rank: idx + 1,
            name: '$name (Poul $poolCode)',
            avatarUrl: u['avatarUrl']?.toString(),
            pointsText: '$pts Pwen • $wins Viktwa',
          ),
        );
      }),
    );
  }

  Widget _buildGroupMatchesList(List<dynamic> matches, int groupNum) {
    if (matches.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF07287A).withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF64B5F6)),
        ),
        child: Text(
          'Kalandriye match 1v1 Gwoup $groupNum nan ap jenere otomatikman\ndepi chak poul 4 ekip ranpli (4/4 jwè).',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
      );
    }

    return Column(
      children: matches.map((raw) {
        final m = raw as Map<String, dynamic>;
        final p1 = m['player1'] as Map<String, dynamic>? ?? {};
        final p2 = m['player2'] as Map<String, dynamic>? ?? {};
        final p1Name = p1['username']?.toString() ?? p1['fullName']?.toString() ?? 'Jwè 1';
        final p2Name = p2['username']?.toString() ?? p2['fullName']?.toString() ?? 'Jwè 2';
        final pool = m['poolCode']?.toString() ?? 'A';
        final day = (m['matchDay'] as num?)?.toInt() ?? 1;
        final sched = _formatSchedule(m['scheduledAt']?.toString());
        final status = m['status']?.toString() ?? 'SCHEDULED';

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFF5F9FF), Color(0xFFE3EEFF)]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06237A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Poul $pool • Jounen $day',
                      style: const TextStyle(color: Color(0xFFFFE047), fontSize: 11, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    sched,
                    style: const TextStyle(color: Color(0xFF0D47A1), fontSize: 11.5, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p1Name,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF06237A), fontSize: 14, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: status == 'COMPLETED' ? const Color(0xFF1DB954) : const Color(0xFFFFC815),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      status == 'COMPLETED' ? '${m['p1Score']} - ${m['p2Score']}' : '1v1 VS',
                      style: TextStyle(
                        color: status == 'COMPLETED' ? Colors.white : const Color(0xFF06237A),
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      p2Name,
                      textAlign: TextAlign.left,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF06237A), fontSize: 14, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildGoldQualifiersPoster(List<dynamic> qualifiers) {
    if (qualifiers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF051D66)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFD11A), width: 2),
        ),
        child: const Column(
          children: [
            Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD11A), size: 42),
            SizedBox(height: 8),
            Text(
              'Afich Ofisyèl 32 Kalifye Gran Chanpyona Gold',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFFFE047), fontSize: 15, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: 6),
            Text(
              'Lis 32 kalifye yo (3 premye nan chak gwoup + 2 meyè 4yèm plas) ap pibliye isit la kou faz gwoup la fini!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return Column(
      children: qualifiers.map((raw) {
        final q = raw as Map<String, dynamic>;
        final u = q['user'] as Map<String, dynamic>? ?? {};
        final name = u['fullName']?.toString() ?? u['username']?.toString() ?? 'Kalifye Gold';
        final seed = (q['seed'] as num?)?.toInt() ?? 1;
        final goldPool = q['goldPoolCode']?.toString() ?? 'G1';

        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _RankRowCard(
            rank: seed,
            name: '$name • Poul Gold $goldPool',
            avatarUrl: u['avatarUrl']?.toString(),
            pointsText: 'Kalifye Ofisyèl Gran Final Gold',
          ),
        );
      }).toList(),
    );
  }

  Widget _buildGeneralLeaderboardView(BuildContext context, dynamic currentUser) {
    final currentUserId = currentUser?.id ?? '';
    final currentEvent = _events.isNotEmpty && _selectedEventIndex < _events.length
        ? _events[_selectedEventIndex]
        : null;

    final eventTitle = currentEvent != null
        ? (currentEvent['title']?.toString() ?? 'Pi bon jwè yo')
        : 'Pi bon jwè yo';

    final rawBoard = currentEvent != null
        ? (currentEvent['leaderboard'] as List<dynamic>? ?? [])
        : <dynamic>[];

    List<dynamic> board = List<dynamic>.from(rawBoard);
    if (_selectedTab == 1 && currentUserId.isNotEmpty) {
      board = board.where((e) => e['userId']?.toString() == currentUserId).toList();
    } else if (_selectedTab == 2) {
      board = board.take(10).toList();
    } else if (_selectedTab == 3) {
      board = board.take(20).toList();
    }

    final isJoined = rawBoard.any((e) => e['userId']?.toString() == currentUserId);
    final isCompleted = currentEvent?['status']?.toString() == 'COMPLETED';

    int myRank = 0;
    num myPoints = currentUser?.wallet?.balance ?? 0;
    for (int i = 0; i < rawBoard.length; i++) {
      if (rawBoard[i]['userId']?.toString() == currentUserId) {
        myRank = (rawBoard[i]['rank'] as num?)?.toInt() ?? (i + 1);
        myPoints = (rawBoard[i]['points'] as num?) ?? 0;
        break;
      }
    }

    return Column(
      children: [
        if (_events.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06237A),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF90CAF9), width: 1.4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedEventIndex,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF072166),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFFFFD11A)),
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                        items: List.generate(_events.length, (i) {
                          final ev = _events[i];
                          final st = ev['status'] == 'COMPLETED' ? ' (Final)' : ' (Aktif)';
                          return DropdownMenuItem<int>(
                            value: i,
                            child: Text('${ev['title']}$st', maxLines: 1, overflow: TextOverflow.ellipsis),
                          );
                        }),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedEventIndex = val);
                        },
                      ),
                    ),
                  ),
                ),
                if (currentEvent != null && !isCompleted && !isJoined) ...[
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1DB954),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    onPressed: () => _joinEvent(currentEvent['id'].toString()),
                    child: const Text('Patisipe', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ],
              ],
            ),
          ),

        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFF07287A),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF64B5F6), width: 1.5),
            ),
            child: Row(
              children: [
                _LeaderboardTabBtn(
                  icon: Icons.emoji_events_rounded,
                  label: 'Top Jeneral',
                  selected: _selectedTab == 0,
                  onTap: () => setState(() => _selectedTab = 0),
                ),
                _LeaderboardTabBtn(
                  icon: Icons.groups_rounded,
                  label: 'Zanmi yo',
                  selected: _selectedTab == 1,
                  onTap: () => setState(() => _selectedTab = 1),
                ),
                _LeaderboardTabBtn(
                  icon: Icons.calendar_month_rounded,
                  label: 'Semèn sa a',
                  selected: _selectedTab == 2,
                  onTap: () => setState(() => _selectedTab = 2),
                ),
                _LeaderboardTabBtn(
                  icon: Icons.bar_chart_rounded,
                  label: 'Mwa sa a',
                  selected: _selectedTab == 3,
                  onTap: () => setState(() => _selectedTab = 3),
                ),
              ],
            ),
          ),
        ),

        Expanded(
          child: _loadingEvents
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)))
              : RefreshIndicator(
                  onRefresh: _fetchEvents,
                  child: board.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 60),
                            Center(
                              child: Text(
                                'Poko gen jwè klase nan kategori sa a.\nJwe pati yo pou w pran premye plas la!',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                          itemCount: board.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (_, idx) {
                            final entry = board[idx];
                            final rank = (entry['rank'] as num?)?.toInt() ?? (idx + 1);
                            final u = entry['user'] as Map<String, dynamic>? ?? {};
                            final name = (u['fullName']?.toString().isNotEmpty ?? false)
                                ? u['fullName'].toString()
                                : (u['username']?.toString() ?? 'Jwè LidoLakay');
                            final avatarUrl = u['avatarUrl']?.toString();
                            final pts = (entry['points'] as num?) ?? 0;

                            return _RankRowCard(
                              rank: rank,
                              name: name,
                              avatarUrl: avatarUrl,
                              pointsText: '${_formatNumber(pts)} Pwen',
                            );
                          },
                        ),
                ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF051D66)]),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
            ),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFD11A), size: 28),
                    Text(
                      myRank > 0 ? '#$myRank' : 'Mwen',
                      style: const TextStyle(color: Color(0xFFFFE047), fontSize: 11, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        (currentUser?.fullName.isNotEmpty ?? false) ? currentUser!.fullName : 'Mwen',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        '${_formatNumber(myPoints)} Pwen',
                        style: const TextStyle(color: Color(0xFFFFE047), fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _showMyPerformanceModal(context, currentUser, myRank, myPoints, eventTitle),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)]),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'Detay Pèfòmans >',
                      style: TextStyle(color: Color(0xFF06237A), fontSize: 11, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GoldPrizeCard extends StatelessWidget {
  final String medal;
  final String amount;
  final List<Color> colors;
  final Color borderColor;
  final Color accentColor;

  const _GoldPrizeCard({
    required this.medal,
    required this.amount,
    required this.colors,
    required this.borderColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.8),
      ),
      child: Column(
        children: [
          Icon(Icons.workspace_premium_rounded, color: accentColor, size: 22),
          const SizedBox(height: 2),
          Text(
            medal,
            style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: TextStyle(color: accentColor, fontSize: 13.5, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardTabBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LeaderboardTabBtn({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                  )
                : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: selected ? const Color(0xFF06237A) : Colors.white, size: 18),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? const Color(0xFF06237A) : Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankRowCard extends StatelessWidget {
  final int rank;
  final String name;
  final String? avatarUrl;
  final String pointsText;

  const _RankRowCard({
    required this.rank,
    required this.name,
    this.avatarUrl,
    required this.pointsText,
  });

  @override
  Widget build(BuildContext context) {
    final bool isTop1 = rank == 1;
    final bool isTop2 = rank == 2;
    final bool isTop3 = rank == 3;
    final bool isPodium = isTop1 || isTop2 || isTop3;

    List<Color> bgColors;
    Color borderColor;
    Color medalColor;

    if (isTop1) {
      bgColors = const [Color(0xFFFFF176), Color(0xFFFFCA28)];
      borderColor = const Color(0xFFFFF9C4);
      medalColor = const Color(0xFFFFA000);
    } else if (isTop2) {
      bgColors = const [Color(0xFFECEFF1), Color(0xFFB0BEC5)];
      borderColor = Colors.white;
      medalColor = const Color(0xFF78909C);
    } else if (isTop3) {
      bgColors = const [Color(0xFFFFCC80), Color(0xFFE69138)];
      borderColor = const Color(0xFFFFE0B2);
      medalColor = const Color(0xFFBF6516);
    } else {
      bgColors = const [Color(0xFFF5F9FF), Color(0xFFE3EEFF)];
      borderColor = const Color(0xFF90CAF9);
      medalColor = const Color(0xFF0D47A1);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: bgColors),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: isPodium ? 2 : 1.4),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 5, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isPodium ? Colors.white.withValues(alpha: 0.85) : const Color(0xFF0D47A1),
              border: Border.all(color: isPodium ? medalColor : const Color(0xFF64B5F6), width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: TextStyle(
                color: isPodium ? medalColor : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: isPodium ? medalColor : const Color(0xFF1976D2), width: 2),
              color: const Color(0xFF1565C0),
            ),
            child: ClipOval(
              child: (avatarUrl != null && avatarUrl!.isNotEmpty)
                  ? Image.network(
                      avatarUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, color: Colors.white, size: 22),
                    )
                  : const Icon(Icons.person_rounded, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF06237A),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 16),
                    const SizedBox(width: 4),
                    Text(
                      pointsText,
                      style: const TextStyle(
                        color: Color(0xFF0D3B8E),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isPodium)
            Icon(Icons.workspace_premium_rounded, color: medalColor, size: 30)
          else
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '—',
                style: TextStyle(color: Color(0xFF072166), fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ),
        ],
      ),
    );
  }
}

class _PerfStatRow extends StatelessWidget {
  final String label;
  final String value;

  const _PerfStatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF334E88), fontSize: 13.5, fontWeight: FontWeight.w700)),
          Text(value, style: const TextStyle(color: Color(0xFF072166), fontSize: 14.5, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}