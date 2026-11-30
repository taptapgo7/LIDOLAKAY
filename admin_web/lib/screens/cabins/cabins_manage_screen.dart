import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/admin_api_client.dart';
import '../../core/theme/admin_theme.dart';

class CabinsManageScreen extends StatefulWidget {
  const CabinsManageScreen({super.key});

  @override
  State<CabinsManageScreen> createState() => _CabinsManageScreenState();
}

class _CabinsManageScreenState extends State<CabinsManageScreen> {
  int _activeTab = 0;
  var _cabins = [];
  var _transactions = [];
  bool _loading = true;
  String _filterType = 'ALL';
  String _searchQuery = '';

  final _identifierCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _cabinNameCtrl = TextEditingController(text: 'Kabin Santral');
  final _noteCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  String _action = 'CREDIT';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _amountCtrl.dispose();
    _cabinNameCtrl.dispose();
    _noteCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        AdminApiClient().dio.get('/cabins').catchError((_) => throw Exception('cabins')),
        AdminApiClient().dio.get('/admin/transactions').catchError((_) => throw Exception('tx')),
      ]);

      final cabinRaw = results[0].data['data'];
      var cabinList = [];
      if (cabinRaw is List) {
        cabinList = List.from(cabinRaw);
      } else if (cabinRaw is Map && cabinRaw['cabins'] is List) {
        cabinList = List.from(cabinRaw['cabins'] as List);
      }

      final txRaw = results[1].data['data'];
      var txList = [];
      if (txRaw is List) {
        txList = List.from(txRaw);
      } else if (txRaw is Map && txRaw['transactions'] is List) {
        txList = List.from(txRaw['transactions'] as List);
      }

      final normalizedTx = [];
      for (final item in txList) {
        final m = item is Map ? Map.from(item) : {};
        final note = (m['adminNote'] ?? m['note'] ?? '').toString();
        final method = (m['method'] ?? '').toString().toUpperCase();
        final typeRaw = (m['type'] ?? '').toString().toUpperCase();
        final isCabin = note.toLowerCase().contains('kabin') ||
            note.toLowerCase().contains('cabin') ||
            method.contains('CABIN') ||
            typeRaw.contains('CABIN');

        String txAction = 'CREDIT';
        if (typeRaw.contains('DEBIT') ||
            typeRaw.contains('WITHDRAW') ||
            note.toLowerCase().contains('debete') ||
            note.toLowerCase().contains('debit')) {
          txAction = 'DEBIT';
        }

        final userMap = m['user'] is Map ? Map.from(m['user'] as Map) : {};
        final playerLabel = userMap['username'] != null
            ? '@${userMap['username']}'
            : (userMap['fullName'] ?? m['identifier'] ?? m['targetPhone'] ?? 'Jwè').toString();

        normalizedTx.add({
          'id': (m['id'] ?? '').toString(),
          'player': playerLabel,
          'cabin': (m['cabinName'] ?? _extractCabinFromNote(note) ?? 'Kabin Santral').toString(),
          'action': txAction,
          'amount': double.tryParse((m['amount'] ?? 0).toString()) ?? 0.0,
          'status': (m['status'] ?? 'COMPLETED').toString(),
          'note': note.isEmpty ? (method.isNotEmpty ? method : 'Operasyon Bous') : note,
          'createdAt': _parseDate(m['createdAt']),
          'isCabin': isCabin,
        });
      }

      if (mounted) {
        setState(() {
          _cabins = cabinList;
          _transactions = normalizedTx;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _extractCabinFromNote(String note) {
    final match = RegExp(r'\[([^\]]+)\]').firstMatch(note);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  DateTime _parseDate(dynamic raw) {
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw)?.toLocal() ?? DateTime.now();
    }
    return DateTime.now();
  }

  bool _isToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  Future<void> _submitBalanceAdjustment() async {
    final identifier = _identifierCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (identifier.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mete idantifyan jwè a (@pseudo, telefòn oswa imèl) ak yon montan > 0')),
      );
      return;
    }

    final cabinName = _cabinNameCtrl.text.trim().isEmpty ? 'Kabin Santral' : _cabinNameCtrl.text.trim();
    final rawNote = _noteCtrl.text.trim();
    final formattedNote = rawNote.isEmpty
        ? '[$cabinName] ${_action == 'CREDIT' ? 'Kredite' : 'Debete'} nan kabin'
        : '[$cabinName] $rawNote';

    setState(() => _submitting = true);
    try {
      await AdminApiClient().dio.post('/cabins/adjust-balance', data: {
        'identifier': identifier,
        'action': _action,
        'amount': amount,
        'cabinName': cabinName,
        'note': formattedNote,
      });

      if (!mounted) return;
      _amountCtrl.clear();
      _noteCtrl.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _action == 'CREDIT'
                ? 'Vant / Kredi ${amount.toStringAsFixed(0)} HTG anrejistre pou $identifier!'
                : 'Debi ${amount.toStringAsFixed(0)} HTG anrejistre pou $identifier!',
          ),
        ),
      );
      await _loadAllData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erè pandan operasyon kabin an: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayTx = _transactions.where((t) => _isToday((t as Map)['createdAt'] as DateTime)).toList();
    final todayCredits = todayTx.where((t) => (t as Map)['action'] == 'CREDIT').fold(
      0.0,
      (sum, t) => sum + (((t as Map)['amount'] as double?) ?? 0.0),
    );
    final todayDebits = todayTx.where((t) => (t as Map)['action'] == 'DEBIT').fold(
      0.0,
      (sum, t) => sum + (((t as Map)['amount'] as double?) ?? 0.0),
    );
    final netToday = todayCredits - todayDebits;

    final filteredTx = _transactions.where((item) {
      final t = item as Map;
      final matchesType = _filterType == 'ALL' || t['action'] == _filterType;
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          t['player'].toString().toLowerCase().contains(q) ||
          t['cabin'].toString().toLowerCase().contains(q) ||
          t['note'].toString().toLowerCase().contains(q) ||
          t['id'].toString().toLowerCase().contains(q);
      return matchesType && matchesQuery;
    }).toList();

    final fmt = NumberFormat('#,##0', 'en_US');

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AdminTheme.cardNavy,
                  AdminTheme.goldPrimary.withValues(alpha: 0.14),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AdminTheme.goldPrimary.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdminTheme.goldPrimary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.storefront_rounded, color: AdminTheme.deepNavy, size: 28),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ESPAS KABIN & RAPÒ AKTIVITE JODI A',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AdminTheme.goldPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Suiv lavant/kredi jounen an, operasyon bous jwè yo, ak done detaye chak tranzaksyon.',
                        style: TextStyle(fontSize: 13, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.goldPrimary,
                    foregroundColor: AdminTheme.deepNavy,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onPressed: _loadAllData,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Mete Ajou'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _buildStatTile(
                title: 'VANN / KREDITE JODI A',
                value: '${fmt.format(todayCredits)} HTG',
                subtitle: '${todayTx.where((t) => (t as Map)['action'] == 'CREDIT').length} operasyon jodi a',
                icon: Icons.trending_up_rounded,
                accent: const Color(0xFF22C55E),
              ),
              _buildStatTile(
                title: 'DEBETE / RETRÈ JODI A',
                value: '${fmt.format(todayDebits)} HTG',
                subtitle: '${todayTx.where((t) => (t as Map)['action'] == 'DEBIT').length} operasyon jodi a',
                icon: Icons.trending_down_rounded,
                accent: AdminTheme.ludoRed,
              ),
              _buildStatTile(
                title: 'BALANS NÈT JODI A',
                value: '${fmt.format(netToday)} HTG',
                subtitle: DateFormat('dd/MM/yyyy').format(DateTime.now()),
                icon: Icons.account_balance_wallet_rounded,
                accent: AdminTheme.goldPrimary,
              ),
              _buildStatTile(
                title: 'TOTAL TRANZAKSYON',
                value: '${_transactions.length}',
                subtitle: 'Done anrejistre nan sistèm nan',
                icon: Icons.receipt_long_rounded,
                accent: const Color(0xFF38BDF8),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              ChoiceChip(
                selected: _activeTab == 0,
                selectedColor: AdminTheme.goldPrimary,
                label: Text(
                  'Operasyon Kabin & Bous',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _activeTab == 0 ? AdminTheme.deepNavy : Colors.white,
                  ),
                ),
                onSelected: (_) => setState(() => _activeTab = 0),
              ),
              const SizedBox(width: 12),
              ChoiceChip(
                selected: _activeTab == 1,
                selectedColor: AdminTheme.goldPrimary,
                label: Text(
                  'Paj Dènye Aktivite & Done Tranzaksyon (${_transactions.length})',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _activeTab == 1 ? AdminTheme.deepNavy : Colors.white,
                  ),
                ),
                onSelected: (_) => setState(() => _activeTab = 1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _activeTab == 0
                    ? _buildCabinOperationsView()
                    : _buildRecentActivityAndTableView(filteredTx, fmt),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      width: 255,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminTheme.cardNavy,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.white60)),
        ],
      ),
    );
  }

  Widget _buildCabinOperationsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          color: AdminTheme.cardNavy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AdminTheme.goldPrimary.withValues(alpha: 0.3)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Anrejistre Kredi / Vant oswa Debi Nan Kabin (HTG)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _identifierCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Jwè (@pseudo / tel / imèl)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 145,
                      child: DropdownButtonFormField<String>(
                        initialValue: _action,
                        decoration: const InputDecoration(
                          labelText: 'Operasyon',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'CREDIT', child: Text('Kredite / Vann (+)')),
                          DropdownMenuItem(value: 'DEBIT', child: Text('Debete (-)')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _action = v);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: TextField(
                        controller: _amountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Montan (HTG)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 185,
                      child: TextField(
                        controller: _cabinNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Non Kabin',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _noteCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nòt / Referans',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminTheme.goldPrimary,
                        foregroundColor: AdminTheme.deepNavy,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      ),
                      onPressed: _submitting ? null : _submitBalanceAdjustment,
                      icon: _submitting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.check_circle_rounded),
                      label: const Text('Valide Operasyon'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Kabin Disponib Yo',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _cabins.isEmpty
              ? const Center(
                  child: Card(
                    color: AdminTheme.cardNavy,
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Kabin Santral aktif. Ou ka kredite oswa debete jwè dirèkteman nan fòm ki anwo a, epi wè tout detay nan paj Dènye Aktivite & Done Tranzaksyon.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: _cabins.length,
                  itemBuilder: (context, idx) {
                    final item = _cabins[idx];
                    final map = item is Map ? Map.from(item) : {'name': item.toString()};
                    final title = (map['name'] ?? map['title'] ?? map['code'] ?? 'Kabin #${idx + 1}').toString();
                    final subtitle = (map['description'] ?? map['status'] ?? map['stake'] ?? 'Sèvis Kabin Lido Lakay').toString();
                    return Card(
                      color: AdminTheme.cardNavy,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AdminTheme.goldPrimary,
                          child: Icon(Icons.meeting_room_rounded, color: AdminTheme.deepNavy),
                        ),
                        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(subtitle),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminTheme.goldPrimary.withValues(alpha: 0.2),
                            foregroundColor: AdminTheme.goldPrimary,
                          ),
                          onPressed: () {
                            _cabinNameCtrl.text = title;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Kabin "$title" chwazi')),
                            );
                          },
                          child: const Text('Chwazi Kabin'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRecentActivityAndTableView(List filteredTx, NumberFormat fmt) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              selected: _filterType == 'ALL',
              label: const Text('Tout'),
              onSelected: (_) => setState(() => _filterType = 'ALL'),
            ),
            ChoiceChip(
              selected: _filterType == 'CREDIT',
              label: const Text('Vant / Kredite (+)'),
              onSelected: (_) => setState(() => _filterType = 'CREDIT'),
            ),
            ChoiceChip(
              selected: _filterType == 'DEBIT',
              label: const Text('Debete (-)'),
              onSelected: (_) => setState(() => _filterType = 'DEBIT'),
            ),
            SizedBox(
              width: 280,
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: const InputDecoration(
                  hintText: 'Chèche jwè, kabin oswa nòt...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: filteredTx.isEmpty
              ? const Center(child: Text('Okenn tranzaksyon pa ko anrejistre pou filtè sa a.'))
              : Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AdminTheme.cardNavy,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(AdminTheme.sidebarNavy),
                        columns: const [
                          DataColumn(label: Text('Dat & Lè', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary))),
                          DataColumn(label: Text('Jwè', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary))),
                          DataColumn(label: Text('Kabin', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary))),
                          DataColumn(label: Text('Tip', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary))),
                          DataColumn(label: Text('Montan (HTG)', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary))),
                          DataColumn(label: Text('Estati', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary))),
                          DataColumn(label: Text('Detay / Nòt', style: TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary))),
                        ],
                        rows: filteredTx.map((item) {
                          final tx = item as Map;
                          final isCredit = tx['action'] == 'CREDIT';
                          final dt = tx['createdAt'] as DateTime;
                          final amount = (tx['amount'] as double?) ?? 0.0;
                          return DataRow(
                            cells: [
                              DataCell(Text(DateFormat('dd/MM/yyyy HH:mm').format(dt))),
                              DataCell(Text(tx['player'].toString(), style: const TextStyle(fontWeight: FontWeight.w600))),
                              DataCell(Text(tx['cabin'].toString())),
                              DataCell(
                                Text(
                                  isCredit ? 'KREDITE (+)' : 'DEBETE (-)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isCredit ? const Color(0xFF22C55E) : AdminTheme.ludoRed,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${isCredit ? '+' : '-'}${fmt.format(amount)} HTG',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isCredit ? const Color(0xFF22C55E) : AdminTheme.ludoRed,
                                  ),
                                ),
                              ),
                              DataCell(Text(tx['status'].toString())),
                              DataCell(
                                SizedBox(
                                  width: 260,
                                  child: Text(
                                    tx['note'].toString(),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}