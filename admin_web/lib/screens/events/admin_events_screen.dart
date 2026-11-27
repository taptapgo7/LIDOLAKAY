import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/admin_api_client.dart';
import '../../core/theme/admin_theme.dart';

class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({super.key});

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  List<dynamic> _events = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => _loading = true);
    try {
      final res = await AdminApiClient().dio.get('/admin/events');
      if (mounted) {
        setState(() {
          _events = res.data['data'] as List<dynamic>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openCreateEventDialog() {
    final titleCtrl = TextEditingController();
    final rulesCtrl = TextEditingController(
      text: '1. Chak pati bay pwen selon klasman an.\n2. Bonus +1 pwen pou chak pyon advèsè ou manje.\n3. Prim yo kredite otomatikman sou bous ganyan yo lè dat finisman an rive.',
    );
    final feeCtrl = TextEditingController(text: '250');
    String mode = 'FOUR_PLAYER';
    DateTime startsAt = DateTime.now();
    DateTime endsAt = DateTime.now().add(const Duration(days: 3));
    Uint8List? bannerBytes;
    String? bannerName;

    final List<TextEditingController> prizeCtrls = [
      TextEditingController(text: '5000'),
      TextEditingController(text: '2500'),
      TextEditingController(text: '1500'),
      TextEditingController(text: '750'),
      TextEditingController(text: '500'),
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AdminTheme.cardNavy,
          title: const Text('Kreye Nouvo Evènman / Chanpyona'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Tit Evènman an', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: mode,
                    decoration: const InputDecoration(labelText: 'Fòma Pati yo (2 Jwè oswa 4 Jwè)', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'FOUR_PLAYER', child: Text('Evènman 4 Jwè (Tab Konplè 4 Koulè)')),
                      DropdownMenuItem(value: 'TWO_PLAYER', child: Text('Evènman 2 Jwè (1v1 Tèt-a-Tèt)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => mode = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: feeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Frè Enskripsyon pa Jwè (HTG)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: startsAt,
                              firstDate: DateTime.now().subtract(const Duration(days: 1)),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (d != null) setModalState(() => startsAt = d);
                          },
                          icon: const Icon(Icons.calendar_today),
                          label: Text('Kòmanse: ${DateFormat('dd/MM/yyyy').format(startsAt)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: endsAt,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (d != null) setModalState(() => endsAt = d);
                          },
                          icon: const Icon(Icons.event_available),
                          label: Text('Fini: ${DateFormat('dd/MM/yyyy').format(endsAt)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
                      if (picked != null) {
                        final bytes = await picked.readAsBytes();
                        setModalState(() {
                          bannerBytes = bytes;
                          bannerName = picked.name;
                        });
                      }
                    },
                    icon: const Icon(Icons.image),
                    label: Text(bannerName == null ? 'Chwazi Afich / Imaj Chanpyona a' : 'Imaj: $bannerName ✓'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: rulesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Règ Evènman an', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Prim Ganyan yo (Top ${prizeCtrls.length})', style: const TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary)),
                      TextButton.icon(
                        onPressed: () {
                          if (prizeCtrls.length < 15) {
                            setModalState(() => prizeCtrls.add(TextEditingController(text: '250')));
                          }
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('+ Ajoute Plas'),
                      ),
                    ],
                  ),
                  ...List.generate(prizeCtrls.length, (idx) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          SizedBox(width: 90, child: Text('Plas #${idx + 1}:', style: const TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(
                            child: TextField(
                              controller: prizeCtrls[idx],
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(suffixText: 'HTG', isDense: true, border: OutlineInputBorder()),
                            ),
                          ),
                          if (prizeCtrls.length > 1)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AdminTheme.ludoRed),
                              onPressed: () => setModalState(() => prizeCtrls.removeAt(idx)),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anile')),
            ElevatedButton(
              onPressed: () async {
                final prizes = List.generate(
                  prizeCtrls.length,
                  (i) => {'rank': i + 1, 'amount': double.tryParse(prizeCtrls[i].text.trim()) ?? 0},
                );
                final formMap = <String, dynamic>{
                  'title': titleCtrl.text.trim(),
                  'mode': mode,
                  'entryFee': double.tryParse(feeCtrl.text.trim()) ?? 0,
                  'rulesText': rulesCtrl.text.trim(),
                  'startsAt': startsAt.toIso8601String(),
                  'endsAt': endsAt.toIso8601String(),
                  'prizes': jsonEncode(prizes),
                };
                if (bannerBytes != null && bannerName != null) {
                  formMap['banner'] = MultipartFile.fromBytes(bannerBytes!, filename: bannerName);
                }
                await AdminApiClient().dio.post('/admin/events', data: FormData.fromMap(formMap));
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _loadEvents();
              },
              child: const Text('Pibliye Evènman an'),
            ),
          ],
        ),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Jesyon Evènman & Chanpyona (Top 5 / Top 10)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.goldPrimary, foregroundColor: AdminTheme.deepNavy),
                onPressed: _openCreateEventDialog,
                icon: const Icon(Icons.emoji_events),
                label: const Text('+ Kreye Nouvo Evènman'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _events.length,
                    itemBuilder: (context, idx) {
                      final ev = _events[idx];
                      final prizes = (ev['prizes'] as List<dynamic>? ?? []);
                      final board = (ev['leaderboard'] as List<dynamic>? ?? []);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AdminTheme.goldPrimary,
                            child: Text(ev['mode'] == 'TWO_PLAYER' ? '2J' : '4J', style: const TextStyle(color: AdminTheme.deepNavy, fontWeight: FontWeight.bold)),
                          ),
                          title: Text('${ev['title']} (${ev['status']})', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            'Enskripsyon: ${ev['entryFee']} HTG • ${board.length} patisipan • Top ${prizes.length} Prim • Fini: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(ev['endsAt']))}',
                          ),
                          trailing: ev['status'] == 'ACTIVE'
                              ? ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.ludoGreen, foregroundColor: Colors.white),
                                  onPressed: () async {
                                    await AdminApiClient().dio.post('/admin/events/${ev['id']}/finalize');
                                    _loadEvents();
                                  },
                                  child: const Text('Fèmen & Peye Ganyan yo'),
                                )
                              : const Chip(label: Text('FINI & PEYE'), backgroundColor: AdminTheme.ludoGreen),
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