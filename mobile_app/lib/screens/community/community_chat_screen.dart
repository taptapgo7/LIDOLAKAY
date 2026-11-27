import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';

class CommunityChatScreen extends StatefulWidget {
  const CommunityChatScreen({super.key});

  @override
  State<CommunityChatScreen> createState() => _CommunityChatScreenState();
}

class _CommunityChatScreenState extends State<CommunityChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<dynamic> _messages = [];
  bool _loading = true;
  bool _sending = false;

  static const List<String> _lidoEmojis = ['🎲', '🏆', '🔥', '😂', '👏', '😱', '💰', '👑', '🇭🇹', '⚡'];

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  void _scrollToBottom() {
    if (!_scrollCtrl.hasClients) return;
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadMessages() async {
    try {
      final res = await ApiClient().dio.get('/community/messages');
      if (mounted) {
        setState(() {
          _messages = (res.data['data'] as List<dynamic>? ?? []);
          _loading = false;
        });
        _scrollToBottom();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendMessage({String? quickEmoji}) async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty && quickEmoji == null) return;
    setState(() => _sending = true);
    try {
      await ApiClient().dio.post('/community/messages', data: {
        'content': text,
        if (quickEmoji != null) 'emoji': quickEmoji,
      });
      _msgCtrl.clear();
      await _loadMessages();
    } catch (_) {}
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final myUserId = context.watch<AuthProvider>().user?.id ?? '';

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
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF041957)]),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                            ),
                            border: Border.all(color: Colors.white, width: 1.6),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF06237A), size: 19),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFF29B6F6), Color(0xFF0277BD)]),
                          border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                        ),
                        child: const Icon(Icons.forum_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fowòm Kominote Lido Lakay',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Sal Diskisyon Jwè Yo',
                              style: TextStyle(color: Color(0xFFFFE047), fontSize: 11.5, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _loadMessages,
                        icon: const Icon(Icons.refresh_rounded, color: Color(0xFFFFD11A)),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _loading && _messages.isEmpty
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)))
                    : _messages.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF041957).withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                                ),
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.forum_rounded, color: Color(0xFFFFD11A), size: 46),
                                    SizedBox(height: 10),
                                    Text(
                                      'Fowòm nan pare pou premye mesaj ou!',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Salye lòt jwè yo, lanse yon defi, oswa pataje yon emoji Lido Lakay.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                            itemCount: _messages.length,
                            itemBuilder: (context, idx) {
                              final m = _messages[idx] as Map<String, dynamic>;
                              final u = (m['user'] as Map<String, dynamic>?) ?? {};
                              final uid = u['id']?.toString() ?? '';
                              final isMe = myUserId.isNotEmpty && uid == myUserId;
                              final level = (u['level'] as num?)?.toInt() ?? 1;
                              final displayName = (u['fullName']?.toString().trim().isNotEmpty ?? false)
                                  ? u['fullName'].toString().trim()
                                  : (u['username']?.toString().trim().isNotEmpty ?? false)
                                      ? '@${u['username'].toString().trim()}'
                                      : 'Jwè Lido Lakay';
                              final avatarUrl = AppConstants.resolveMediaUrl(u['avatarUrl']?.toString());
                              final content = m['content']?.toString() ?? '';
                              final emoji = m['emoji']?.toString() ?? '';
                              final onlyEmoji = content.trim().isEmpty && emoji.isNotEmpty;
                              final dt = DateTime.tryParse(m['createdAt']?.toString() ?? '')?.toLocal();
                              final timeText = dt != null ? DateFormat('HH:mm').format(dt) : '';

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!isMe) ...[
                                      _playerAvatarBadge(
                                        avatarUrl: avatarUrl,
                                        fallbackText: displayName,
                                        level: level,
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                                        decoration: BoxDecoration(
                                          gradient: isMe
                                              ? const LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [Color(0xFF1976D2), Color(0xFF0D47A1)],
                                                )
                                              : const LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [Color(0xFF0A389E), Color(0xFF041957)],
                                                ),
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(18),
                                            topRight: const Radius.circular(18),
                                            bottomLeft: Radius.circular(isMe ? 18 : 4),
                                            bottomRight: Radius.circular(isMe ? 4 : 18),
                                          ),
                                          border: Border.all(
                                            color: isMe ? const Color(0xFFFFD11A) : const Color(0xFF64B5F6),
                                            width: isMe ? 1.8 : 1.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.28),
                                              blurRadius: 6,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    displayName,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.w900,
                                                      fontSize: 12.5,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                                                  decoration: BoxDecoration(
                                                    gradient: const LinearGradient(
                                                      colors: [Color(0xFFFFE047), Color(0xFFFFA800)],
                                                    ),
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Text(
                                                    'Nivo $level',
                                                    style: const TextStyle(
                                                      color: Color(0xFF061E63),
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              '$emoji $content'.trim(),
                                              style: TextStyle(
                                                fontSize: onlyEmoji ? 28 : 14,
                                                color: Colors.white,
                                                height: 1.3,
                                              ),
                                            ),
                                            if (timeText.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Align(
                                                alignment: Alignment.bottomRight,
                                                child: Text(
                                                  timeText,
                                                  style: const TextStyle(color: Colors.white60, fontSize: 10),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (isMe) ...[
                                      const SizedBox(width: 8),
                                      _playerAvatarBadge(
                                        avatarUrl: avatarUrl,
                                        fallbackText: displayName,
                                        level: level,
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
              ),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  scrollDirection: Axis.horizontal,
                  itemCount: _lidoEmojis.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) => GestureDetector(
                    onTap: _sending ? null : () => _sendMessage(quickEmoji: _lidoEmojis[idx]),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A389E).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 1.4),
                      ),
                      child: Center(
                        child: Text(_lidoEmojis[idx], style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF041957),
                  border: Border(top: BorderSide(color: const Color(0xFFFFD11A).withValues(alpha: 0.5), width: 1.5)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sending ? null : _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Ekri yon mesaj bay tout jwè yo...',
                          hintStyle: const TextStyle(color: Colors.white60, fontSize: 13.5),
                          filled: true,
                          fillColor: const Color(0xFF0A389E),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: Color(0xFF64B5F6), width: 1.4),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: Color(0xFFFFD11A), width: 2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _sending ? null : () => _sendMessage(),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                          ),
                          border: Border.all(color: Colors.white, width: 1.8),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: const Icon(Icons.send_rounded, color: Color(0xFF06237A), size: 23),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playerAvatarBadge({
    required String avatarUrl,
    required String fallbackText,
    required int level,
  }) {
    final initial = fallbackText.replaceAll('@', '').trim().isNotEmpty
        ? fallbackText.replaceAll('@', '').trim().substring(0, 1).toUpperCase()
        : 'J';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFA800)]),
            border: Border.all(color: Colors.white, width: 1.8),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 5, offset: const Offset(0, 2)),
            ],
          ),
          padding: const EdgeInsets.all(2),
          child: ClipOval(
            child: avatarUrl.isNotEmpty
                ? Image.network(
                    avatarUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF0A389E),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17),
                      ),
                    ),
                  )
                : Container(
                    color: const Color(0xFF0A389E),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xFF041957),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFFD11A), width: 1),
          ),
          child: Text(
            'N$level',
            style: const TextStyle(color: Color(0xFFFFE047), fontSize: 9.5, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}