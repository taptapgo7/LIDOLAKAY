import 'package:flutter/material.dart';

class AgentSupportScreen extends StatelessWidget {
  const AgentSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <Map<String, dynamic>>[
      {
        'title': 'Chat an Dirèk',
        'subtitle': 'Pale ak ekip sipò Lido Lakay kounye a',
        'icon': Icons.chat,
      },
      {
        'title': 'Rele Nou',
        'subtitle': '+509 44 44 44 44',
        'icon': Icons.phone,
      },
      {
        'title': 'Imèl Nou',
        'subtitle': 'support@lidolakay.ht',
        'icon': Icons.email,
      },
      {
        'title': 'Kesyon Moun Poze Souvan (FAQ)',
        'subtitle': 'Gid depo OTP, retrè PIN, ak komisyon ajan',
        'icon': Icons.help_outline,
      },
    ];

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
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                    ),
                    const Expanded(
                      child: Text(
                        'Sant Sipò 24/7',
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
                const SizedBox(height: 16),
                for (final item in items)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: ListTile(
                      leading: Icon(item['icon'] as IconData, color: const Color(0xFF06236B), size: 28),
                      title: Text(
                        item['title'] as String,
                        style: const TextStyle(color: Color(0xFF06236B), fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(item['subtitle'] as String),
                      trailing: const Icon(Icons.chevron_right, color: Color(0xFF06236B)),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${item['title']} — ${item['subtitle']}')),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}