import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/admin_theme.dart';
import '../../providers/admin_support_provider.dart';

class AdminLiveChatScreen extends StatefulWidget {
  const AdminLiveChatScreen({super.key});

  @override
  State<AdminLiveChatScreen> createState() => _AdminLiveChatScreenState();
}

class _AdminLiveChatScreenState extends State<AdminLiveChatScreen> {
  final _replyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sp = context.read<AdminSupportProvider>();
      sp.fetchConversations();
      sp.listenLive();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<AdminSupportProvider>();

    return Row(
      children: [
        Container(
          width: 300,
          decoration: const BoxDecoration(border: Border(right: BorderSide(color: Colors.white12))),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Konvèsasyon Jwè yo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: sp.conversations.length,
                  itemBuilder: (context, index) {
                    final conv = sp.conversations[index];
                    final sender = conv['sender'] as Map<String, dynamic>? ?? {};
                    final roomUserId = conv['roomUserId'].toString();
                    final selected = sp.selectedUserId == roomUserId;

                    return ListTile(
                      selected: selected,
                      selectedTileColor: AdminTheme.goldPrimary.withValues(alpha: 0.15),
                      title: Text(sender['fullName']?.toString() ?? roomUserId),
                      subtitle: Text(conv['content']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () => sp.selectConversation(roomUserId),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: sp.selectedUserId == null
              ? const Center(child: Text('Chwazi yon konvèsasyon sou bò gòch la'))
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: sp.currentThread.length,
                        itemBuilder: (context, index) {
                          final msg = sp.currentThread[index];
                          final isAdmin = msg['isFromAdmin'] == true;
                          return Align(
                            alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isAdmin ? AdminTheme.royalBlue : AdminTheme.cardNavy,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: isAdmin ? AdminTheme.goldPrimary : Colors.white24),
                              ),
                              child: Text(msg['content']?.toString() ?? ''),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _replyController,
                              onSubmitted: (_) {
                                sp.sendReply(_replyController.text);
                                _replyController.clear();
                              },
                              decoration: const InputDecoration(
                                hintText: 'Ekri repons ou bay jwè a...',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              sp.sendReply(_replyController.text);
                              _replyController.clear();
                            },
                            icon: const Icon(Icons.send),
                            label: const Text('Voye'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}