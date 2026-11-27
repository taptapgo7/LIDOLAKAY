import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../models/support_message_model.dart';
import '../../providers/support_provider.dart';

class LiveChatScreen extends StatefulWidget {
  const LiveChatScreen({super.key});

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sp = context.read<SupportProvider>();
      sp.loadHistory().then((_) => _scrollToBottom());
      sp.listenLive();
    });
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    context.read<SupportProvider>().sendMessage(text);
    _msgController.clear();
    _scrollToBottom();
  }

  Future<void> _pickAndSendProof(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85, maxWidth: 1600);
    if (picked == null || !mounted) return;
    final caption = _msgController.text.trim();
    if (caption.isNotEmpty) {
      _msgController.clear();
    }
    final err = await context.read<SupportProvider>().sendAttachment(File(picked.path), caption: caption);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: Colors.red.shade800, content: Text(err)),
      );
    } else {
      _scrollToBottom();
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF071B54),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pataje yon Prèv oswa Fichye',
                style: TextStyle(color: Color(0xFFFFD11A), fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Voye kapti ekran resi MonCash/Natcash oswa nenpòt foto prèv bay ajan an.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _sourceBtn(
                      icon: Icons.photo_library_rounded,
                      label: 'Galri Foto',
                      colors: const [Color(0xFF29B6F6), Color(0xFF0277BD)],
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickAndSendProof(ImageSource.gallery);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _sourceBtn(
                      icon: Icons.camera_alt_rounded,
                      label: 'Pran Foto',
                      colors: const [Color(0xFF66BB6A), Color(0xFF1B5E20)],
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickAndSendProof(ImageSource.camera);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceBtn({
    required IconData icon,
    required String label,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white70, width: 1.6),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  void _openFullImage(String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.network(imageUrl, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: CircleAvatar(
                backgroundColor: const Color(0xFFFFD11A),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF061E63)),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<SupportProvider>();

    String? activeAgentName;
    for (int i = sp.messages.length - 1; i >= 0; i--) {
      if (sp.messages[i].isFromAdmin) {
        activeAgentName = sp.messages[i].senderName;
        break;
      }
    }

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
                            gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)]),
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
                          gradient: const LinearGradient(colors: [Color(0xFF66BB6A), Color(0xFF1B5E20)]),
                          border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                        ),
                        child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 25),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeAgentName ?? 'Ajan Sèvis Kliyan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(color: Color(0xFF4ADE80), shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Asistans Dirèk Lido Lakay',
                                  style: TextStyle(color: Color(0xFFFFE047), fontSize: 11.5, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => sp.loadHistory(),
                        icon: const Icon(Icons.refresh_rounded, color: Color(0xFFFFD11A)),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: sp.isLoading && sp.messages.isEmpty
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A)))
                    : sp.messages.isEmpty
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
                                    Icon(Icons.support_agent_rounded, color: Color(0xFFFFD11A), size: 48),
                                    SizedBox(height: 10),
                                    Text(
                                      'Byenvini nan Sipò Dirèk Lido Lakay',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Ekri mesaj ou oswa peze ikòn foto a pou w voye yon prèv bay ajan nou an.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: Colors.white70, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                            itemCount: sp.messages.length,
                            itemBuilder: (context, index) {
                              final m = sp.messages[index];
                              return _buildMessageBubble(m);
                            },
                          ),
              ),

              if (sp.isUploading)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  color: const Color(0xFF041957),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFFD11A)),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Ap voye fichye prèv la bay ajan an...',
                        style: TextStyle(color: Color(0xFFFFE047), fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),

              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF041957),
                  border: Border(top: BorderSide(color: const Color(0xFFFFD11A).withValues(alpha: 0.5), width: 1.5)),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _showAttachmentOptions,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFF29B6F6), Color(0xFF0277BD)]),
                          border: Border.all(color: Colors.white, width: 1.6),
                        ),
                        child: const Icon(Icons.attach_file_rounded, color: Colors.white, size: 24),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _msgController,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Ekri mesaj ou bay ajan an...',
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
                      onTap: _send,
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

  Widget _buildMessageBubble(SupportMessageModel m) {
    final isMe = !m.isFromAdmin;
    final resolvedImage = AppConstants.resolveMediaUrl(m.attachmentUrl);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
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
                  colors: [Color(0xFF092A7A), Color(0xFF041447)],
                ),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          border: Border.all(
            color: isMe ? const Color(0xFF90CAF9) : const Color(0xFFFFD11A),
            width: isMe ? 1.4 : 1.8,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 6, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user_rounded, color: Color(0xFFFFD11A), size: 15),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Ajan: ${m.senderName}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFE047),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
            ],
            if (resolvedImage.isNotEmpty) ...[
              GestureDetector(
                onTap: () => _openFullImage(resolvedImage),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    resolvedImage,
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      padding: const EdgeInsets.all(10),
                      color: Colors.black26,
                      child: const Row(
                        children: [
                          Icon(Icons.insert_drive_file_rounded, color: Color(0xFFFFD11A)),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text('Fichye Prèv Voye', style: TextStyle(color: Colors.white, fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (m.content.isNotEmpty) const SizedBox(height: 6),
            ],
            if (m.content.isNotEmpty)
              Text(
                m.content,
                style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.3),
              ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                DateFormat('dd/MM • HH:mm').format(m.createdAt.toLocal()),
                style: const TextStyle(fontSize: 10.5, color: Colors.white60, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}