import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;
import '../../firebase_options.dart';

class AuthorizedAgentsScreen extends StatefulWidget {
  const AuthorizedAgentsScreen({super.key});

  @override
  State<AuthorizedAgentsScreen> createState() => _AuthorizedAgentsScreenState();
}

class _AuthorizedAgentsScreenState extends State<AuthorizedAgentsScreen> {
  static const String _storageKey = 'lidolakay_authorized_agents_v1';
  static const String _agentsCollection = 'authorized_agents';
  String _selectedPeriod = 'Jou';
  String _selectedTierFilter = 'TOUT';
  bool _firebaseReady = false;
  final Random _rng = Random.secure();

  final List<Map<String, dynamic>> _planSpecs = const [
    {'tier': 'BRONZE', 'label': 'Bwonz', 'capacity': 50000, 'appBal': 25000, 'cashBox': 25000},
    {'tier': 'SILVER', 'label': 'Silver', 'capacity': 120000, 'appBal': 60000, 'cashBox': 60000},
    {'tier': 'GOLD', 'label': 'Gold', 'capacity': 250000, 'appBal': 125000, 'cashBox': 125000},
    {'tier': 'PLATINUM', 'label': 'Platinum', 'capacity': 500000, 'appBal': 250000, 'cashBox': 250000},
  ];

  final List<Map<String, dynamic>> _agents = [];

  @override
  void initState() {
    super.initState();
    _initAndLoadAgents();
  }

  Future<bool> _ensureFirebaseReady() async {
    if (_firebaseReady) return true;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _firebaseReady = true;
      return true;
    } catch (_) {
      return false;
    }
  }

Future<void> _initAndLoadAgents() async {
await _loadSavedAgents();
final ready = await _ensureFirebaseReady();
if (!ready) {
  if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Firebase poko pare sou web la.')),
    );
  }
  return;
}
try {
  FirebaseFirestore.instance
      .collection(_agentsCollection)
      .snapshots()
      .listen((snap) async {
    final byKey = <String, Map<String, dynamic>>{};
    for (final a in _agents) {
      final k = (a['code'] ?? a['id'] ?? '').toString();
      if (k.isNotEmpty) byKey[k] = a;
    }
    for (final d in snap.docs) {
      final data = Map<String, dynamic>.from(d.data());
      final k = (data['code'] ?? d.id).toString();
      final existing = byKey[k];
      data['docId'] = d.id;
      data['serverSynced'] = true;
      data['docPhotoBytes'] = existing?['docPhotoBytes'];
      data['agentPhotoBytes'] = existing?['agentPhotoBytes'];
      byKey[k] = data;
    }
    if (!mounted) return;
    setState(() {
      _agents
        ..clear()
        ..addAll(byKey.values);
    });
    await _persistAgents();
  }, onError: (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erè senkronizasyon Firestore: $e')),
    );
  });
} catch (e) {
  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Erè lekti Firestore: $e')),
  );
}
}
  Future<void> _loadSavedAgents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList(_storageKey) ?? const <String>[];
      final loaded = <Map<String, dynamic>>[];
      for (final item in rawList) {
        final decoded = jsonDecode(item);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final docB64 = map['docPhotoBase64'] as String?;
          final agentB64 = map['agentPhotoBase64'] as String?;
          map['docPhotoBytes'] = (docB64 != null && docB64.isNotEmpty) ? base64Decode(docB64) : null;
          map['agentPhotoBytes'] = (agentB64 != null && agentB64.isNotEmpty) ? base64Decode(agentB64) : null;
          map['serverSynced'] = map['serverSynced'] == true;
          loaded.add(map);
        }
      }
      if (!mounted) return;
      setState(() {
        _agents
          ..clear()
          ..addAll(loaded);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erè chajman ajan lokal yo: $e')),
      );
    }
  }

  dynamic _toEncodableValue(dynamic v) {
    if (v == null || v is num || v is bool || v is String) return v;
    if (v is DateTime) return v.toIso8601String();
    if (v is Uint8List) return base64Encode(v);
    if (v is List) return v.map(_toEncodableValue).toList();
    if (v is Map) {
      final out = <String, dynamic>{};
      v.forEach((key, val) {
        out[key.toString()] = _toEncodableValue(val);
      });
      return out;
    }
    try {
      final dynamic dt = (v as dynamic).toDate();
      if (dt is DateTime) return dt.toIso8601String();
    } catch (_) {}
    return v.toString();
  }

  Future<void> _persistAgents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serialized = <String>[];
      for (final agent in _agents) {
        final copy = Map<String, dynamic>.from(agent);
        final docBytes = copy.remove('docPhotoBytes') as Uint8List?;
        final agentBytes = copy.remove('agentPhotoBytes') as Uint8List?;
        final docB64 = docBytes != null ? base64Encode(docBytes) : '';
        final agentB64 = agentBytes != null ? base64Encode(agentBytes) : '';
        if (docB64.length + agentB64.length > 1500000) {
          copy['docPhotoBase64'] = '';
          copy['agentPhotoBase64'] = '';
        } else {
          copy['docPhotoBase64'] = docB64;
          copy['agentPhotoBase64'] = agentB64;
        }
        final safeCopy = _toEncodableValue(copy);
        serialized.add(jsonEncode(safeCopy));
      }
      await prefs.setStringList(_storageKey, serialized);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sov lokal pasyèl: $e')),
      );
    }
  }
  Future<bool> _syncAgentWithRemoteServer(Map<String, dynamic> agent) async {
    final ready = await _ensureFirebaseReady();
    if (!ready) return false;
    try {
      final code = (agent['code'] ?? '').toString().trim().toUpperCase();
      final docId = (agent['docId'] ?? (code.isNotEmpty ? code : agent['id'])).toString();
      final payload = <String, dynamic>{
        'id': agent['id'],
        'name': agent['name'],
        'code': code,
        'username': (agent['username'] ?? '').toString().trim().toLowerCase(),
        'password': agent['password'],
        'country': agent['country'],
        'city': agent['city'],
        'address': agent['address'],
        'phones': agent['phones'] ?? const <String>[],
        'email': (agent['email'] ?? '').toString().trim().toLowerCase(),
        'docType': agent['docType'],
        'docPhotoName': agent['docPhotoName'] ?? '',
        'agentPhotoName': agent['agentPhotoName'] ?? '',
        'tier': agent['tier'],
        'status': agent['status'],
        'appBalance': agent['appBalance'],
        'cashBoxBalance': agent['cashBoxBalance'],
        'dailyWithdrawUsed': agent['dailyWithdrawUsed'],
        'commissionDay': agent['commissionDay'],
        'commissionMonth': agent['commissionMonth'],
        'commissionYear': agent['commissionYear'],
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance
          .collection(_agentsCollection)
          .doc(docId)
          .set(payload, SetOptions(merge: true));
      agent['docId'] = docId;
      return true;
    } catch (_) {
      return false;
    }
  }

  String _formatHtg(num amount) {
    final fixed = amount.toDouble().toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts[1];
    final buf = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(intPart[i]);
    }
    return '${buf.toString()}.$decPart HTG';
  }

  String _generateAgentCode() {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const digits = '23456789';
    const mixed = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String code;
    do {
      final buf = StringBuffer('LDK');
      for (int i = 0; i < 4; i++) {
        buf.write(mixed[_rng.nextInt(mixed.length)]);
      }
      buf.write(letters[_rng.nextInt(letters.length)]);
      buf.write(digits[_rng.nextInt(digits.length)]);
      code = buf.toString();
    } while (_agents.any((a) => a['code'] == code));
    return code;
  }

  String _generateUsernameFromFullName(String fullName) {
    final cleaned = fullName
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .trim();
    final tokens = cleaned.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final base = tokens.isEmpty ? 'ajan.lidolakay' : tokens.join('.');
    if (!_agents.any((a) => a['username'] == base)) return base;
    int suffix = 10 + _rng.nextInt(89);
    while (_agents.any((a) => a['username'] == '$base$suffix')) {
      suffix = 10 + _rng.nextInt(89);
    }
    return '$base$suffix';
  }

  String _generateStrongPassword() {
    const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnopqrstuvwxyz';
    const digits = '23456789';
    const symbols = '@#%&*!?';
    const all = '$upper$lower$digits$symbols';
    final chars = <String>[
      upper[_rng.nextInt(upper.length)],
      lower[_rng.nextInt(lower.length)],
      digits[_rng.nextInt(digits.length)],
      symbols[_rng.nextInt(symbols.length)],
    ];
    for (int i = 0; i < 6; i++) {
      chars.add(all[_rng.nextInt(all.length)]);
    }
    chars.shuffle(_rng);
    return chars.join();
  }

  Future<({String name, Uint8List bytes})?> _pickImageFile({bool useCamera = false}) async {
    final completer = Completer<({String name, Uint8List bytes})?>();
    final input = web.document.createElement('input') as web.HTMLInputElement;
    input.type = 'file';
    input.accept = 'image/png,image/jpeg,image/webp,image/gif';
    if (useCamera) {
      input.setAttribute('capture', 'user');
    }
    late final JSFunction onChangeFn;
    onChangeFn = ((web.Event _) {
      input.removeEventListener('change', onChangeFn);
      final web.FileList? files = input.files;
      if (files == null || files.length == 0) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final web.File? file = files.item(0);
      if (file == null) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final reader = web.FileReader();
      late final JSFunction onLoadFn;
      onLoadFn = ((web.Event __) {
        reader.removeEventListener('load', onLoadFn);
        final JSAny? res = reader.result;
        if (res != null && res.isA<JSArrayBuffer>()) {
          final bytes = (res as JSArrayBuffer).toDart.asUint8List();
          if (bytes.isEmpty) {
            if (!completer.isCompleted) completer.complete(null);
            return;
          }
          if (!completer.isCompleted) {
            completer.complete((name: file.name, bytes: bytes));
          }
        } else {
          if (!completer.isCompleted) completer.complete(null);
        }
      }).toJS;
      reader.addEventListener('load', onLoadFn);
      reader.readAsArrayBuffer(file);
    }).toJS;
    input.addEventListener('change', onChangeFn);
    input.click();
    return completer.future;
  }

  Widget _safeMemoryImage({
    required Uint8List bytes,
    required double width,
    required double height,
    required double radius,
    required IconData fallbackIcon,
  }) {
    if (bytes.isEmpty) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: Colors.grey.shade200,
        ),
        child: Icon(fallbackIcon, color: Colors.grey.shade700),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.memory(
        bytes,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          color: Colors.grey.shade200,
          child: Icon(fallbackIcon, color: Colors.grey.shade700),
        ),
      ),
    );
  }

  void _changeAgentTier(int index, String newTier) {
    final spec = _planSpecs.firstWhere((p) => p['tier'] == newTier);
    setState(() {
      _agents[index]['tier'] = newTier;
      _agents[index]['appBalance'] = ((spec['appBal'] as num?) ?? 0).toDouble();
      _agents[index]['cashBoxBalance'] = ((spec['cashBox'] as num?) ?? 0).toDouble();
    });
    _persistAgents();
    _syncAgentWithRemoteServer(_agents[index]);
  }

  void _toggleApproval(int index) {
    setState(() {
      _agents[index]['status'] = _agents[index]['status'] == 'APWOUVE' ? 'AN ATANT' : 'APWOUVE';
    });
    _persistAgents();
    _syncAgentWithRemoteServer(_agents[index]);
  }

  Future<void> _openAgentFileDialog(int index) async {
    final agent = _agents[index];
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final username = (agent['username'] ?? '').toString();
            final password = (agent['password'] ?? '').toString();
            final code = (agent['code'] ?? '').toString();
            final name = (agent['name'] ?? '').toString();
            final status = (agent['status'] ?? '').toString();
            final tier = (agent['tier'] ?? '').toString();
            final phones = (agent['phones'] as List<dynamic>?)?.cast<String>() ?? const <String>[];
            final synced = agent['serverSynced'] == true;
            final summary = 'Ajan: $name | Kòd: $code | Non itilizatè: $username | Modpas: $password';

            return AlertDialog(
              title: Text('Dosye Ajan — $name'),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kòd Ajan: $code', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      SelectableText('Non itilizatè (Username): $username'),
                      const SizedBox(height: 6),
                      SelectableText('Modpas anrejistre: $password'),
                      const SizedBox(height: 6),
                      Text('Plan: $tier • Estati: $status'),
                      const SizedBox(height: 6),
                      Text('Peyi / Vil / Adrès: ${agent['country']} • ${agent['city']} • ${agent['address']}'),
                      const SizedBox(height: 6),
                      Text('Telefòn: ${phones.join(' / ')}'),
                      const SizedBox(height: 6),
                      Text('Imèl: ${agent['email']}'),
                      const SizedBox(height: 6),
                      Text('Pyès: ${agent['docType']}'),
                      const SizedBox(height: 10),
                      Text(
                        synced
                            ? 'Eta sèvè: Senkronize sou Cloud Firestore.'
                            : 'Eta sèvè: Lokal sèlman (peze Senkronize pou voye sou sèvè a).',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton.icon(
                  onPressed: () async {
                    final ok = await _syncAgentWithRemoteServer(agent);
                    if (!mounted) return;
                    setState(() => _agents[index]['serverSynced'] = ok);
                    await _persistAgents();
                    setDialogState(() {});
                  },
                  icon: const Icon(Icons.cloud_sync),
                  label: const Text('Senkronize'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final nextPass = _generateStrongPassword();
                    setState(() {
                      _agents[index]['password'] = nextPass;
                    });
                    final ok = await _syncAgentWithRemoteServer(_agents[index]);
                    if (!mounted) return;
                    setState(() => _agents[index]['serverSynced'] = ok);
                    await _persistAgents();
                    setDialogState(() {});
                  },
                  icon: const Icon(Icons.lock_reset),
                  label: const Text('Nouvo Modpas'),
                ),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: summary));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kowòdone ajan an kopye.')),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Kopye'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Fèmen'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showCredentialsDialog(Map<String, dynamic> agent) async {
    final idx = _agents.indexOf(agent);
    if (idx != -1) {
      await _openAgentFileDialog(idx);
      return;
    }
    final username = (agent['username'] ?? '').toString();
    final password = (agent['password'] ?? '').toString();
    final code = (agent['code'] ?? '').toString();
    final name = (agent['name'] ?? '').toString();
    final summary = 'Ajan: $name | Kòd: $code | Non itilizatè: $username | Modpas: $password';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kowòdone Koneksyon Ajan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Non Ajan: $name', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Kòd Ajan: $code'),
            const SizedBox(height: 6),
            SelectableText('Non itilizatè (Username): $username'),
            const SizedBox(height: 6),
            SelectableText('Modpas anrejistre: $password'),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: summary));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Kowòdone ajan an kopye.')),
              );
            },
            icon: const Icon(Icons.copy),
            label: const Text('Kopye'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fèmen'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddAgentDialog() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController(text: _generateAgentCode());
    final countryCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final phone1Ctrl = TextEditingController();
    final phone2Ctrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final docTypeCtrl = TextEditingController();
    String selectedTier = 'BRONZE';
    String selectedStatus = 'APWOUVE';
    String? docPhotoName;
    Uint8List? docPhotoBytes;
    String? agentPhotoName;
    Uint8List? agentPhotoBytes;
    final created = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              title: const Text('Ajoute Nouvo Ajan Otorize'),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Non konplè ajan an')),
                      const SizedBox(height: 10),
                      TextField(
                        controller: codeCtrl,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Kòd Ajan Otomatik (Lèt + Chif)',
                          suffixIcon: IconButton(
                            tooltip: 'Rejenere Kòd',
                            onPressed: () => setModalState(() => codeCtrl.text = _generateAgentCode()),
                            icon: const Icon(Icons.refresh),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: TextField(controller: countryCtrl, decoration: const InputDecoration(labelText: 'Peyi'))),
                          const SizedBox(width: 10),
                          Expanded(child: TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'Vil'))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Adrès')),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: TextField(controller: phone1Ctrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Nimewo telefòn 1'))),
                          const SizedBox(width: 10),
                          Expanded(child: TextField(controller: phone2Ctrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Nimewo telefòn 2 (Opsyonèl)'))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Imèl ajan')),
                      const SizedBox(height: 10),
                      TextField(controller: docTypeCtrl, decoration: const InputDecoration(labelText: 'Tip Pyès (CIN / Paspo / Lisans)')),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedTier,
                        decoration: const InputDecoration(labelText: 'Plan Ajan'),
                        items: _planSpecs.map((p) => DropdownMenuItem<String>(value: p['tier'] as String, child: Text('${p['label']} (${_formatHtg(p['capacity'] as num)})'))).toList(),
                        onChanged: (v) { if (v != null) setModalState(() => selectedTier = v); },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        decoration: const InputDecoration(labelText: 'Estati Kont'),
                        items: const [
                          DropdownMenuItem(value: 'APWOUVE', child: Text('APWOUVE')),
                          DropdownMenuItem(value: 'AN ATANT', child: Text('AN ATANT')),
                        ],
                        onChanged: (v) { if (v != null) setModalState(() => selectedStatus = v); },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await _pickImageFile(useCamera: false);
                                if (picked != null) {
                                  setModalState(() { docPhotoName = picked.name; docPhotoBytes = picked.bytes; });
                                }
                              },
                              icon: const Icon(Icons.badge),
                              label: Text(docPhotoName == null ? 'Foto Pyès Ajan' : 'Pyès: $docPhotoName', overflow: TextOverflow.ellipsis),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await _pickImageFile(useCamera: true);
                                if (picked != null) {
                                  setModalState(() { agentPhotoName = picked.name; agentPhotoBytes = picked.bytes; });
                                }
                              },
                              icon: const Icon(Icons.camera_alt),
                              label: Text(agentPhotoName == null ? 'Foto Ajan' : 'Foto: $agentPhotoName', overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                      ),
                      if (docPhotoBytes != null || agentPhotoBytes != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            if (docPhotoBytes != null)
                              _safeMemoryImage(
                                bytes: docPhotoBytes!,
                                width: 84,
                                height: 64,
                                radius: 8,
                                fallbackIcon: Icons.badge,
                              ),
                            if (agentPhotoBytes != null)
                              _safeMemoryImage(
                                bytes: agentPhotoBytes!,
                                width: 72,
                                height: 72,
                                radius: 8,
                                fallbackIcon: Icons.person,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Anile')),
                ElevatedButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final code = codeCtrl.text.trim().toUpperCase();
                    if (name.isEmpty || code.isEmpty) return;
                    final spec = _planSpecs.firstWhere((p) => p['tier'] == selectedTier);
                    final phones = [phone1Ctrl.text.trim(), phone2Ctrl.text.trim()].where((p) => p.isNotEmpty).toList();
                    final generatedUsername = _generateUsernameFromFullName(name);
                    final generatedPassword = _generateStrongPassword();
                    Navigator.of(ctx).pop(<String, dynamic>{
                      'id': 'AG-${(_agents.length + 1).toString().padLeft(3, '0')}',
                      'name': name,
                      'code': code,
                      'username': generatedUsername,
                      'password': generatedPassword,
                      'country': countryCtrl.text.trim(),
                      'city': cityCtrl.text.trim(),
                      'address': addressCtrl.text.trim(),
                      'phones': phones,
                      'email': emailCtrl.text.trim(),
                      'docType': docTypeCtrl.text.trim(),
                      'docPhotoName': docPhotoName ?? '',
                      'docPhotoBytes': docPhotoBytes,
                      'agentPhotoName': agentPhotoName ?? '',
                      'agentPhotoBytes': agentPhotoBytes,
                      'tier': selectedTier,
                      'status': selectedStatus,
                      'serverSynced': false,
                      'appBalance': ((spec['appBal'] as num?) ?? 0).toDouble(),
                      'cashBoxBalance': ((spec['cashBox'] as num?) ?? 0).toDouble(),
                      'dailyWithdrawUsed': 0.0,
                      'commissionDay': 0.0,
                      'commissionMonth': 0.0,
                      'commissionYear': 0.0,
                    });
                  },
                  child: const Text('Anrejistre Ajan'),
                ),
              ],
            );
          },
        );
      },
    );
    nameCtrl.dispose(); codeCtrl.dispose(); countryCtrl.dispose(); cityCtrl.dispose(); addressCtrl.dispose(); phone1Ctrl.dispose(); phone2Ctrl.dispose(); emailCtrl.dispose(); docTypeCtrl.dispose();
    if (created != null && mounted) {
      final synced = await _syncAgentWithRemoteServer(created);
      created['serverSynced'] = synced;
      if (!mounted) return;
      setState(() {
        _agents.add(created);
        _selectedTierFilter = 'TOUT';
      });
      await _persistAgents();
      await _showCredentialsDialog(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredAgents = _selectedTierFilter == 'TOUT' ? _agents : _agents.where((a) => a['tier'] == _selectedTierFilter).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajan Otorize Lido Lakay — Admin'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ElevatedButton.icon(onPressed: _openAddAgentDialog, icon: const Icon(Icons.person_add_alt_1), label: const Text('Ajoute Ajan')),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<String>(
              value: _selectedPeriod,
              underline: const SizedBox.shrink(),
              items: const ['Jou', 'Mwa', 'Ane'].map((p) => DropdownMenuItem(value: p, child: Text('Peryòd: $p'))).toList(),
              onChanged: (val) { if (val != null) setState(() => _selectedPeriod = val); },
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _openAddAgentDialog,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Ajoute Ajan'),
                ),
                ChoiceChip(label: const Text('TOUT PLAN'), selected: _selectedTierFilter == 'TOUT', onSelected: (_) => setState(() => _selectedTierFilter = 'TOUT')),
                ..._planSpecs.map((p) {
                  final tier = p['tier'] as String;
                  return ChoiceChip(label: Text('${p['label']} (${_formatHtg(p['capacity'] as num)})'), selected: _selectedTierFilter == tier, onSelected: (_) => setState(() => _selectedTierFilter = tier));
                }),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Règ aktif: Depo gratis (0% frè, OTP 6 chif) • Retrè max /jou jwè • Pataj 57.14% sistèm / 42.86% ajan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredAgents.isEmpty
                  ? const Center(child: Text('Poko gen ajan otorize anrejistre. Peze Ajoute Ajan pou kreye youn.'))
                  : ListView.separated(
                      itemCount: filteredAgents.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        final agent = filteredAgents[idx];
                        final realIdx = _agents.indexOf(agent);
                        final phones = (agent['phones'] as List<dynamic>?)?.cast<String>() ?? const <String>[];
                        final photoBytes = agent['agentPhotoBytes'] as Uint8List?;
                        final docBytes = agent['docPhotoBytes'] as Uint8List?;
                        final synced = agent['serverSynced'] == true;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (photoBytes != null)
                                  _safeMemoryImage(
                                    bytes: photoBytes,
                                    width: 56,
                                    height: 56,
                                    radius: 28,
                                    fallbackIcon: Icons.person,
                                  ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(minWidth: 260, maxWidth: 420),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${agent['name']} • ${agent['code']} (@${agent['username']})',
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        '${agent['country']} • ${agent['city']} • ${agent['address']}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Tel: ${phones.join(' / ')} • Imèl: ${agent['email']}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Pyès: ${agent['docType']} • Estati: ${agent['status']} • Modpas: ${agent['password']}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const Text(
                                        'Balans App:  | Kès Kabin: ',
                                      ),
                                      Text(
                                        synced ? 'Sèvè: Senkronize' : 'Sèvè: Lokal sèlman',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                if (docBytes != null)
                                  _safeMemoryImage(
                                    bytes: docBytes,
                                    width: 76,
                                    height: 54,
                                    radius: 8,
                                    fallbackIcon: Icons.badge,
                                  ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Komisyon ($_selectedPeriod): '),
                                      const Text('Retrè jounen an: '),
                                    ],
                                  ),
                                ),
                                DropdownButton<String>(
                                  value: agent['tier'] as String,
                                  items: _planSpecs.map((p) => DropdownMenuItem<String>(value: p['tier'] as String, child: Text(p['label'] as String))).toList(),
                                  onChanged: (val) { if (val != null) _changeAgentTier(realIdx, val); },
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _openAgentFileDialog(realIdx),
                                  icon: const Icon(Icons.folder_shared),
                                  label: const Text('Dosye'),
                                ),
                                ElevatedButton(
                                  onPressed: () => _toggleApproval(realIdx),
                                  child: Text(agent['status'] == 'APWOUVE' ? 'Mete An Atant' : 'Apwouve Ajan'),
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
      ),
    );
  }
}