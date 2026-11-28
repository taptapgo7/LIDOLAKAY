import 'package:flutter/material.dart';

class AuthorizedAgentsScreen extends StatefulWidget {
  const AuthorizedAgentsScreen({super.key});

  @override
  State<AuthorizedAgentsScreen> createState() => _AuthorizedAgentsScreenState();
}

class _AuthorizedAgentsScreenState extends State<AuthorizedAgentsScreen> {
  String _selectedPeriod = 'Jou';
  String _selectedTierFilter = 'TOUT';

  final List> _planSpecs = const [
    {
      'tier': 'BRONZE',
      'label': 'Bwonz',
      'capacity': 50000,
      'appBal': 25000,
      'cashBox': 25000,
    },
    {
      'tier': 'SILVER',
      'label': 'Silver',
      'capacity': 120000,
      'appBal': 60000,
      'cashBox': 60000,
    },
    {
      'tier': 'GOLD',
      'label': 'Gold',
      'capacity': 250000,
      'appBal': 125000,
      'cashBox': 125000,
    },
    {
      'tier': 'PLATINUM',
      'label': 'Platinum',
      'capacity': 500000,
      'appBal': 250000,
      'cashBox': 250000,
    },
  ];

  final List> _agents = [
    {
      'id': 'AG-001',
      'name': 'Jean Baptiste',
      'code': 'LDC-8492',
      'tier': 'GOLD',
      'status': 'APWOUVE',
      'docType': 'Paspo / CIN',
      'docExpiry': '2029-08-15',
      'appBalance': 125000,
      'cashBoxBalance': 125000,
      'dailyWithdrawUsed': 34000,
      'commissionDay': 4200,
      'commissionMonth': 88500,
      'commissionYear': 640000,
    },
    {
      'id': 'AG-002',
      'name': 'Nadège Pierre',
      'code': 'LDC-3107',
      'tier': 'SILVER',
      'status': 'AN ATANT',
      'docType': 'Lisans Komès / CIN',
      'docExpiry': '2027-04-20',
      'appBalance': 60000,
      'cashBoxBalance': 60000,
      'dailyWithdrawUsed': 12000,
      'commissionDay': 1800,
      'commissionMonth': 39200,
      'commissionYear': 295000,
    },
  ];

  int _getPeriodCommission(Map<String, dynamic> agent) {
    switch (_selectedPeriod) {
      case 'Mwa':
        return agent['commissionMonth'] as int;
      case 'Ane':
        return agent['commissionYear'] as int;
      default:
        return agent['commissionDay'] as int;
    }
  }

  void _changeAgentTier(int index, String newTier) {
    final spec = _planSpecs.firstWhere((p) => p['tier'] == newTier);
    setState(() {
      _agents[index]['tier'] = newTier;
      _agents[index]['appBalance'] = spec['appBal'];
      _agents[index]['cashBoxBalance'] = spec['cashBox'];
    });
  }

  void _toggleApproval(int index) {
    setState(() {
      _agents[index]['status'] =
          _agents[index]['status'] == 'APWOUVE' ? 'AN ATANT' : 'APWOUVE';
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredAgents = _selectedTierFilter == 'TOUT'
        ? _agents
        : _agents.where((a) => a['tier'] == _selectedTierFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajan Otorize Lido Lakay — Admin'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<String>(
              value: _selectedPeriod,
              underline: const SizedBox.shrink(),
              items: const ['Jou', 'Mwa', 'Ane']
                  .map((p) => DropdownMenuItem(value: p, child: Text('Peryòd: $p')))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedPeriod = val);
              },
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
              children: [
                ChoiceChip(
                  label: const Text('TOUT PLAN'),
                  selected: _selectedTierFilter == 'TOUT',
                  onSelected: (_) => setState(() => _selectedTierFilter = 'TOUT'),
                ),
                ..._planSpecs.map((p) {
                  final tier = p['tier'] as String;
                  return ChoiceChip(
                    label: Text('${p['label']} (${p['capacity']} HTG)'),
                    selected: _selectedTierFilter == tier,
                    onSelected: (_) => setState(() => _selectedTierFilter = tier),
                  );
                }),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Règle aktif: Depo gratis (0% frè, OTP 6 chif) • Retrè max 100,000 HTG/jou jwè • Pataj 57.14% sistèm / 42.86% ajan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: filteredAgents.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final agent = filteredAgents[idx];
                  final realIdx = _agents.indexOf(agent);
                  final comm = _getPeriodCommission(agent);

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${agent['name']} • ${agent['code']}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Pyès: ${agent['docType']} (Ekspire: ${agent['docExpiry']}) • Estati: ${agent['status']}',
                                ),
                                Text(
                                  'Balans App: ${agent['appBalance']} HTG | Kès Kabin: ${agent['cashBoxBalance']} HTG',
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Komisyon ($_selectedPeriod): $comm HTG'),
                                Text('Retrè jounen an: ${agent['dailyWithdrawUsed']} HTG'),
                              ],
                            ),
                          ),
                          DropdownButton<String>(
                            value: agent['tier'] as String,
                            items: _planSpecs
                                .map((p) => DropdownMenuItem<String>(
                                      value: p['tier'] as String,
                                      child: Text(p['label'] as String),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) _changeAgentTier(realIdx, val);
                            },
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: () => _toggleApproval(realIdx),
                            child: Text(
                              agent['status'] == 'APWOUVE'
                                  ? 'Mete An Atant'
                                  : 'Apwouve Ajan',
                            ),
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