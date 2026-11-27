import 'package:flutter/material.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kondisyon Itilizasyon')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Text(
          'KONDISYON ITILIZASYON LIDO LAKAY\n\n'
          '1. Laj Legal (18+):\n'
          'Sèlman moun ki gen 18 an oswa plis ki gen dwa kreye kont epi parye sou Lido Lakay.\n\n'
          '2. Règ Jwèt Lido a:\n'
          '• Gode a lanse otomatikman, jwè a chwazi pyon li ak dwèt li.\n'
          '• Lè baz la vid epi jwè a tire 6/X, sistèm nan sòti pyon an epi avanse l otomatikman. Si se 6/6, premye pyon an sòti otomatikman epi jwè a chwazi pou dezyèm 6 la.\n'
          '• Pi gwo zo a dwe jwe anvan.\n'
          '• Manje pyon advèsè a obligatwa depi l posib.\n'
          '• Chak jwè gen 15 segonn pa tou.\n\n'
          '3. Paryaj & Komisyon:\n'
          '• Limit paryaj: 25 HTG a 25,000 HTG.\n'
          '• Platfòm nan preleve 10% komisyon sou po total la, gayan an resevwa 90% imedyatman.',
          style: TextStyle(fontSize: 14, height: 1.6),
        ),
      ),
    );
  }
}