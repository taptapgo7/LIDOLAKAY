import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Politik & Konfidansyalite')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Text(
          'POLITIK KONFIDANSYALITE LIDO LAKAY\n\n'
          '1. Koleksyon Done:\n'
          'Nou kolekte nimewo telefòn ou, non konplè w, vil ou, dat nesans ou (pou verifye ou gen 18 an minimòm), ak dokiman KYC ou sèlman pou sekirite kont ou ak konfòmite finansye.\n\n'
          '2. Pwoteksyon Done & KYC:\n'
          'Dokiman idantite w yo estoke nan yon espas sekirize e yo pa janm vann ni pataje ak okenn twazyèm pati.\n\n'
          '3. Tranzaksyon Finansye:\n'
          'Tout mouvman bous (MonCash / Natcash) ak rezilta pati Lido yo anrejistre sou sèvè sekirize nou an ak chifreman konplè.\n\n'
          '4. Dwa Efase Kont:\n'
          'Ou gen dwa siprime kont ou nenpòt lè nan seksyon Paramèt > Siprime Kont depi balans bous ou a 0 HTG.',
          style: TextStyle(fontSize: 14, height: 1.6),
        ),
      ),
    );
  }
}