import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/agent_profile.dart';
import '../services/firebase_agent_service.dart';

class AgentReportsScreen extends StatefulWidget {
  final AgentProfile profile;

  const AgentReportsScreen({super.key, required this.profile});

  @override
  State<AgentReportsScreen> createState() => _AgentReportsScreenState();
}

class _AgentReportsScreenState extends State<AgentReportsScreen> {
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime.now();

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A6DFF), Color(0xFF06236B), Color(0xFF03123A)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                    ),
                    const Expanded(
                      child: Text(
                        'Rapò Tranzaksyon',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFFFFD426), fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                      icon: const Icon(Icons.home, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickDate(true),
                          child: Text('Debi: ${_fmtDate(_startDate)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _pickDate(false),
                          child: Text('Fen: ${_fmtDate(_endDate)}'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  future: () async {
                    await FirebaseAgentService.instance.ensureInitialized();
                    return FirebaseFirestore.instance
                        .collection('agent_deposits')
                        .where('agentCode', isEqualTo: widget.profile.code)
                        .get();
                  }(),
                  builder: (context, snap) {
                    final docs = snap.data?.docs ?? [];
                    double totalDep = 0;
                    for (final item in docs) {
                      final amt = double.tryParse((item.data()['amount'] ?? 0).toString()) ?? 0;
                      totalDep += amt;
                    }
                    return ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              for (final item in docs) ...[
                                ListTile(
                                  leading: const Icon(Icons.download, color: Colors.green),
                                  title: Text('Depo (${item.data()['playerUsername'] ?? ''})'),
                                  subtitle: Text('Estati: ${item.data()['status'] ?? ''}'),
                                  trailing: Text(
                                    '+${item.data()['amount'] ?? 0} HTG',
                                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w900),
                                  ),
                                ),
                                const Divider(height: 1),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total Depo:', style: TextStyle(fontWeight: FontWeight.w900)),
                                  Text(
                                    '+${totalDep.toStringAsFixed(0)} HTG',
                                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}