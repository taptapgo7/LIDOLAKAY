import 'package:flutter/material.dart';

class AgentIntroScreen extends StatefulWidget {
  final Future<void> Function() onFinishIntro;

  const AgentIntroScreen({super.key, required this.onFinishIntro});

  @override
  State<AgentIntroScreen> createState() => _AgentIntroScreenState();
}

class _AgentIntroScreenState extends State<AgentIntroScreen> {
  final PageController _pageCtrl = PageController();
  int _index = 0;

  final List<Map<String, String>> _pages = const [
    {
      'image': 'assets/images/intro/intro.png',
      'label': 'Paj 1 • Byenvini Ajan',
    },
    {
      'image': 'assets/images/intro/intro1.png',
      'label': 'Paj 2 • Depo & Retrè',
    },
    {
      'image': 'assets/images/intro/intro2.png',
      'label': 'Paj 3 • 4 Plan Ajan',
    },
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _pages.length - 1;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E17),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        p['image']!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(p['label']!),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _index == i ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _index == i ? const Color(0xFFD4AF37) : Colors.white24,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4AF37),
                    foregroundColor: const Color(0xFF0A0E17),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  onPressed: () {
                    if (!isLast) {
                      _pageCtrl.nextPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      );
                    } else {
                      widget.onFinishIntro();
                    }
                  },
                  child: Text(isLast ? 'Ale nan Paj Koneksyon' : 'Kontinye'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}