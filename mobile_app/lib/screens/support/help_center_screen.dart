import 'package:flutter/material.dart';
import 'live_chat_screen.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final faqs = [
      {
        'q': 'Kòman pou m depoze kòb sou kont mwen?',
        'a': 'Ale nan Bous > Depoze, chwazi MonCash oswa Natcash, voye montan an (25 a 25,000 HTG) sou nimewo ki afiche a epi antre ID tranzaksyon an pou validasyon.',
      },
      {
        'q': 'Konbyen tan yon retrè pran?',
        'a': 'Depi kont KYC ou apwouve, retrè yo trete rapid dirèkteman sou nimewo MonCash oswa Natcash ki anrejistre sou kont ou a.',
      },
      {
        'q': 'Poukisa mwen pa ka deplase lòt pyon lè m ka manje?',
        'a': 'Nan Lido Lakay, manje pyon advèsè a se yon règ obligatwa, menm jan pi gwo zo a dwe jwe anvan lè yon sèl pyon ka deplase.',
      },
      {
        'q': 'Kòman sistèm XP ak Nivo a fonksyone?',
        'a': 'Chak pati ou fini ba ou pwen XP (pati gratis ak pati pou lajan). Chak 200 XP fè ou monte yon nivo siperyè sou pwofil ou.',
      },
      {
        'q': 'Kòman Chanpyona Gold la fonksyone?',
        'a': 'Chak kategori gen 160 patisipan divize an 10 gwoup de 16 jwè (4 poul de 4 ekip). 32 meyè yo kalifye pou Gran Final Gold la.',
      },
    ];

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
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.maybePop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                          ),
                          border: Border.all(color: const Color(0xFFFFF59D), width: 2),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF06237A), size: 22),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF082D86)]),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 2),
                      ),
                      child: const Text(
                        'Sant Asistans & FAQ',
                        style: TextStyle(color: Color(0xFFFFE047), fontSize: 16.5, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF082D86),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                      ),
                      child: const Icon(Icons.quiz_rounded, color: Color(0xFFFFD11A), size: 24),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF0A389E), Color(0xFF041957)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.38), blurRadius: 12, offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                center: Alignment(-0.3, -0.3),
                                colors: [Color(0xFFFFF176), Color(0xFFFFB300)],
                              ),
                              border: Border.all(color: Colors.white, width: 2.4),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
                              ],
                            ),
                            child: const Icon(Icons.support_agent_rounded, size: 42, color: Color(0xFF061E63)),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Ou bezwen èd dirèk?',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Ekip sèvis kliyantèl nou an disponib an dirèk pou ede w ak depo, retrè, oswa pati ou.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.white70, height: 1.35),
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveChatScreen())),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0xFFFFE047), Color(0xFFFFA800)],
                                ),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFB26A00).withValues(alpha: 0.7),
                                    offset: const Offset(0, 4),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.chat_rounded, color: Color(0xFF061E63), size: 22),
                                  SizedBox(width: 8),
                                  Text(
                                    'Ouvri Chat Live Sèvis Kliyan',
                                    style: TextStyle(
                                      color: Color(0xFF061E63),
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD11A), size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Kesyon Moun Poze Souvan',
                          style: TextStyle(color: Color(0xFFFFE047), fontSize: 16.5, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(faqs.length, (idx) {
                      final f = faqs[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0A389E), Color(0xFF041957)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFF64B5F6), width: 1.6),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 6, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            iconColor: const Color(0xFFFFD11A),
                            collapsedIconColor: const Color(0xFFFFE047),
                            leading: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(colors: [Color(0xFFFFE047), Color(0xFFFFB300)]),
                                border: Border.all(color: Colors.white, width: 1.4),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${idx + 1}',
                                style: const TextStyle(color: Color(0xFF061E63), fontWeight: FontWeight.w900, fontSize: 14),
                              ),
                            ),
                            title: Text(
                              f['q']!,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFFFD11A).withValues(alpha: 0.45)),
                                  ),
                                  child: Text(
                                    f['a']!,
                                    style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}