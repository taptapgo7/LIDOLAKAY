import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final np = context.read<NotificationProvider>();
      np.fetchNotifications().then((_) => np.markAllAsRead());
    });
  }

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotificationProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasyon')),
      body: np.isLoading && np.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : np.items.isEmpty
              ? const Center(child: Text('Ou pa gen okenn notifikasyon'))
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: np.items.length,
                  itemBuilder: (context, index) {
                    final n = np.items[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppTheme.royalBlue,
                          child: Icon(Icons.notifications_active, color: AppTheme.goldPrimary),
                        ),
                        title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.body),
                            const SizedBox(height: 4),
                            Text(DateFormat('dd/MM/yyyy HH:mm').format(n.createdAt), style: const TextStyle(fontSize: 11, color: Colors.white54)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}