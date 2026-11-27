import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/admin_api_client.dart';
import '../../core/theme/admin_theme.dart';

class UsersManageScreen extends StatefulWidget {
  const UsersManageScreen({super.key});

  @override
  State<UsersManageScreen> createState() => _UsersManageScreenState();
}

class _UsersManageScreenState extends State<UsersManageScreen> {
  final _searchCtrl = TextEditingController();
  var _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchUsers() async {
    setState(() => _loading = true);
    try {
      final q = _searchCtrl.text.trim();
      final res = await AdminApiClient().dio.get('/admin/users', queryParameters: {
        if (q.isNotEmpty) 'search': q,
      });
      final rawData = res.data['data'];
      var list = [];
      if (rawData is List) {
        list = List.from(rawData);
      } else if (rawData is Map && rawData['users'] is List) {
        list = List.from(rawData['users'] as List);
      }
      if (mounted) {
        setState(() {
          _users = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatDateSafe(dynamic raw) {
    if (raw == null) return 'Pa disponib';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    return DateFormat('dd/MM/yyyy HH:mm').format(parsed.toLocal());
  }

  Future<void> _openFullPlayerControlDialog(String userId, [Map? fallbackUser]) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    Map? detail;
    try {
      final res = await AdminApiClient().dio.get('/admin/users/$userId/details');
      final payload = res.data['data'];
      if (payload is Map) {
        detail = Map.from(payload);
      }
    } catch (_) {
      detail = fallbackUser != null ? Map.from(fallbackUser) : null;
    }

    if (!mounted) return;
    Navigator.pop(context);

    if (detail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enposib pou chaje detay jwè sa a')),
      );
      return;
    }

    final walletMap = detail['wallet'] is Map ? Map.from(detail['wallet'] as Map) : {};
    final nameCtrl = TextEditingController(text: (detail['fullName'] ?? '').toString());
    final userCtrl = TextEditingController(text: (detail['username'] ?? '').toString());
    final emailCtrl = TextEditingController(text: (detail['email'] ?? '').toString());
    final phoneCtrl = TextEditingController(text: (detail['phone'] ?? '').toString());
    final cityCtrl = TextEditingController(text: (detail['city'] ?? '').toString());
    final levelCtrl = TextEditingController(text: (detail['level'] ?? 1).toString());
    final xpCtrl = TextEditingController(text: (detail['xp'] ?? 0).toString());
    final walletCtrl = TextEditingController(text: (walletMap['balance'] ?? 0).toString());
    final newPwdCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    bool isBlocked = detail['isBlocked'] == true;
    bool saving = false;

    final deposits = detail['deposits'] is List ? List.from(detail['deposits'] as List) : [];
    final withdrawals = detail['withdrawals'] is List ? List.from(detail['withdrawals'] as List) : [];
    final kycStatus = (detail['kycStatus'] ?? 'NON SOUMÈT').toString();
    final createdText = _formatDateSafe(detail['createdAt']);

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Dialog(
            backgroundColor: AdminTheme.cardNavy,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AdminTheme.goldPrimary.withValues(alpha: 0.45)),
            ),
            child: Container(
              width: 720,
              constraints: const BoxConstraints(maxHeight: 680),
              padding: const EdgeInsets.all(22),
              color: AdminTheme.cardNavy,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.admin_panel_settings, color: AdminTheme.goldPrimary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kontwòl Total: ${detail?['fullName'] ?? 'Jwè'} (@${detail?['username'] ?? ''})',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      Chip(
                        label: Text('KYC: $kycStatus', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID Kont: ${detail?['id'] ?? userId} • Kreye: $createdText',
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                  const Divider(height: 20, color: Colors.white12),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: nameCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Non Konplè', border: OutlineInputBorder()),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: userCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Non Itilizatè (@username)', border: OutlineInputBorder()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: emailCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Adrès Imèl', border: OutlineInputBorder()),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: phoneCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Nimewo Telefòn', border: OutlineInputBorder()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: cityCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Vil', border: OutlineInputBorder()),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: walletCtrl,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Balans Bous (HTG)', border: OutlineInputBorder()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: levelCtrl,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Nivo (Level)', border: OutlineInputBorder()),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: xpCtrl,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(labelText: 'Pwen XP', border: OutlineInputBorder()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: newPwdCtrl,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(
                                    labelText: 'Nouvo Modpas (kite vid si w pa chanje l)',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: newPinCtrl,
                                  maxLength: 4,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: const InputDecoration(
                                    counterText: '',
                                    labelText: 'Nouvo Kòd PIN 4 Chif (opsyonèl)',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Bloke / Sispann Kont sa a',
                              style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.ludoRed),
                            ),
                            value: isBlocked,
                            onChanged: (v) => setModalState(() => isBlocked = v),
                          ),
                          const Divider(height: 18, color: Colors.white12),
                          Text(
                            'Dènye Depo (${deposits.length}) • Dènye Retrè (${withdrawals.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary),
                          ),
                          const SizedBox(height: 6),
                          if (deposits.isEmpty && withdrawals.isEmpty)
                            const Text(
                              'Okenn tranzaksyon finansye pou jwè sa a ankò.',
                              style: TextStyle(fontSize: 12, color: Colors.white60),
                            )
                          else
                            ...deposits.take(4).map((item) {
                              final d = item is Map ? item : {};
                              return Text(
                                '• DEPO ${d['method'] ?? ''}: ${d['amount'] ?? 0} HTG [${d['status'] ?? ''}] - Ref: ${d['externalRef'] ?? ''}',
                                style: const TextStyle(fontSize: 12, color: Colors.white70),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 18, color: Colors.white12),
                  Row(
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: AdminTheme.ludoRed),
                        onPressed: saving
                            ? null
                            : () {
                                Navigator.pop(ctx);
                                _confirmDeleteUser(detail ?? {'id': userId, 'fullName': nameCtrl.text, 'username': userCtrl.text});
                              },
                        icon: const Icon(Icons.delete_forever),
                        label: const Text('Siprime Kont sa a Nèt'),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        child: const Text('Fèmen'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminTheme.goldPrimary,
                          foregroundColor: AdminTheme.deepNavy,
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                setModalState(() => saving = true);
                                try {
                                  await AdminApiClient().dio.patch('/admin/users/$userId/full-control', data: {
                                    'fullName': nameCtrl.text.trim(),
                                    'username': userCtrl.text.trim(),
                                    'email': emailCtrl.text.trim(),
                                    'phone': phoneCtrl.text.trim(),
                                    'city': cityCtrl.text.trim(),
                                    'level': int.tryParse(levelCtrl.text.trim()) ?? 1,
                                    'xp': int.tryParse(xpCtrl.text.trim()) ?? 0,
                                    'walletBalance': double.tryParse(walletCtrl.text.trim()),
                                    'isBlocked': isBlocked,
                                    if (newPwdCtrl.text.trim().isNotEmpty) 'newPassword': newPwdCtrl.text.trim(),
                                    if (newPinCtrl.text.trim().isNotEmpty) 'newPin': newPinCtrl.text.trim(),
                                  });
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  _fetchUsers();
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Tout modifikasyon sou kont jwè a anrejistre!')),
                                    );
                                  }
                                } catch (e) {
                                  if (ctx.mounted) setModalState(() => saving = false);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Erè pandan anrejistreman: $e')),
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.save),
                        label: const Text('Anrejistre Tout Chanjman yo'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmDeleteUser(Map user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminTheme.cardNavy,
        title: const Text('Konfime Sipresyon Kont la', style: TextStyle(color: AdminTheme.ludoRed, fontWeight: FontWeight.bold)),
        content: Text(
          'Èske w sèten ou vle siprime kont "${user['fullName'] ?? ''}" (@${user['username'] ?? ''}) nèt? Aksyon sa a ap efase bous li, mesaj li yo, ak tout done li san retou.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anile')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.ludoRed, foregroundColor: Colors.white),
            onPressed: () async {
              await AdminApiClient().dio.delete('/admin/users/${user['id']}');
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _fetchUsers();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Kont itilizatè a efase nèt nan sistèm nan.')),
                );
              }
            },
            child: const Text('Wi, Siprime Kont la'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Jesyon & Kontwòl Total Jwè yo',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              SizedBox(
                width: 300,
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _fetchUsers(),
                  decoration: InputDecoration(
                    hintText: 'Chèche non, @pseudo, imèl, telefòn...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchUsers),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _users.length,
                    itemBuilder: (context, idx) {
                      final u = _users[idx] is Map ? Map.from(_users[idx] as Map) : {};
                      final wallet = u['wallet'] is Map ? Map.from(u['wallet'] as Map) : {};
                      final bal = wallet['balance'] ?? 0;
                      final blocked = u['isBlocked'] == true;
                      final fullNameStr = (u['fullName'] ?? '').toString();
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: blocked ? AdminTheme.ludoRed : AdminTheme.goldPrimary,
                            child: Text(
                              fullNameStr.isNotEmpty ? fullNameStr[0].toUpperCase() : 'J',
                              style: const TextStyle(color: AdminTheme.deepNavy, fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Row(
                            children: [
                              Text('$fullNameStr (@${u['username'] ?? ''})', style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              if (blocked)
                                const Chip(label: Text('BLOKE', style: TextStyle(fontSize: 10)), backgroundColor: AdminTheme.ludoRed),
                            ],
                          ),
                          subtitle: Text(
                            'Imèl: ${u['email'] ?? 'Non defini'} • Tel: ${u['phone'] ?? ''} • Balans: $bal HTG • Nivo ${u['level'] ?? 1}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.goldPrimary, foregroundColor: AdminTheme.deepNavy),
                                onPressed: () => _openFullPlayerControlDialog((u['id'] ?? '').toString(), u),
                                icon: const Icon(Icons.manage_accounts, size: 18),
                                label: const Text('Ouvri / Modifye'),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Siprime Kont sa a',
                                icon: const Icon(Icons.delete_forever, color: AdminTheme.ludoRed),
                                onPressed: () => _confirmDeleteUser(u),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}