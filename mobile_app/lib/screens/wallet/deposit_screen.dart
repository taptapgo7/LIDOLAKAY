import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import 'cabins_screen.dart';


class DepositScreen extends StatefulWidget {
  const DepositScreen({super.key});

  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  final _amountCtrl = TextEditingController(text: '500');
  String _selectedMethod = 'MONCASH'; // 'MONCASH' oswa 'NATCASH'
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletProvider>().fetchWallet();
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _onValidateDeposit() async {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount < 25) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFB71C1C),
          content: Text('Antre yon montan ki omwen 25 HTG'),
        ),
      );
      return;
    }

    if (_selectedMethod == 'NATCASH') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF0D47A1),
          content: Text('Entegrasyon otomatik Natcash ap aktive byento! Chwazi MonCash pou depo enstantane kounye a.'),
        ),
      );
      return;
    }

    setState(() => _processing = true);
    try {
      final res = await ApiClient().dio.post('/wallet/moncash/create', data: {'amount': amount});
      final data = res.data['data'] as Map<String, dynamic>;
      final redirectUrl = data['redirectUrl']?.toString() ?? '';
      final orderId = data['orderId']?.toString() ?? '';

      if (redirectUrl.isEmpty || orderId.isEmpty) {
        throw Exception('MonCash pa voye lyen pèman an');
      }

      if (!mounted) return;
      setState(() => _processing = false);

      // Louvri paj pèman Digicel Sandbox la nan yon bèl Pop-up anndan aplikasyon an
      final bool? paid = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _MonCashPaymentPopup(
          redirectUrl: redirectUrl,
          orderId: orderId,
          amount: amount,
        ),
      );

      if (paid == true && mounted) {
        final wp = context.read<WalletProvider>();
        final ap = context.read<AuthProvider>();
        final messenger = ScaffoldMessenger.of(context);
        final nav = Navigator.of(context);
        await wp.fetchWallet();
        await ap.refreshProfile();
        messenger.showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1DB954),
            content: Text('Felisitasyon! Bous ou kredite ak ${amount.toInt()} HTG via MonCash!'),
          ),
        );
        nav.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: const Color(0xFFB71C1C), content: Text(ApiClient.extractError(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wp = context.watch<WalletProvider>();
    final currentBalance = wp.wallet?.balance ?? 0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D6EFD),
              Color(0xFF0648C7),
              Color(0xFF032888),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 1. BA ANLÈ STIL LIDO LAKAY
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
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
                            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF06237A), size: 22),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF082D86)]),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                          ),
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                              children: [
                                TextSpan(text: 'Lido', style: TextStyle(color: Color(0xFFFFD11A))),
                                TextSpan(text: 'Lakay', style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC815),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Rechaje Bous Ou',
                            style: TextStyle(color: Color(0xFF06237A), fontSize: 10, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06237A),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFFFD11A), size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${currentBalance.toStringAsFixed(0)} HTG',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 2. KONTNI PRENSIPAL DEPO A
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // BANYÈ TIT
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF051D66)]),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.bolt_rounded, color: Color(0xFFFFD11A), size: 32),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Depo Enstantane & Sekirize',
                                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Chwazi sèvis mobil ou a, mete montan an epi valide dirèkteman isit la.',
                                    style: TextStyle(color: Color(0xFFFFE047), fontSize: 11.5, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),
                      const Text(
                        '1. Chwazi Metòd Peman Ou',
                        style: TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),

                                            const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFFD11A),
                          side: const BorderSide(color: Color(0xFFFFD11A), width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CabinsScreen())),
                        icon: const Icon(Icons.storefront_rounded),
                        label: const Text('Al nan yon Kabin / Pwen Sèvis', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      // DE GWO KAT LOGO MONCASH AK NATCASH
                      Row(
                        children: [
                          Expanded(
                            child: _PaymentLogoCard(
                              title: 'MonCash',
                              subtitle: 'Digicel • Enstantane',
                              assetPath: 'assets/images/payments/moncash.png',
                              accentColor: const Color(0xFFE51C24),
                              selected: _selectedMethod == 'MONCASH',
                              onTap: () => setState(() => _selectedMethod = 'MONCASH'),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _PaymentLogoCard(
                              title: 'Natcash',
                              subtitle: 'Natcom • Mobil',
                              assetPath: 'assets/images/payments/natcash.png',
                              accentColor: const Color(0xFFFF7A00),
                              selected: _selectedMethod == 'NATCASH',
                              onTap: () => setState(() => _selectedMethod = 'NATCASH'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      const Text(
                        '2. Antre Sòm Lajan an (HTG)',
                        style: TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),

                      // KAT MONTAN AK CHWA RAPID
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF06237A)]),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFF64B5F6), width: 1.6),
                        ),
                        child: Column(
                          children: [
                            TextField(
                              controller: _amountCtrl,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFFFE047),
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: const Color(0xFF04174D),
                                suffixText: 'HTG',
                                suffixStyle: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                                hintText: '500',
                                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFFFFD11A), width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFFFFF59D), width: 2.5),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [250, 500, 1000, 2500].map((preset) {
                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: GestureDetector(
                                      onTap: () => setState(() => _amountCtrl.text = '$preset'),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1565C0),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: const Color(0xFFFFD11A), width: 1.4),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '$preset',
                                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // BOUTON VALIDE LÒ LIDO LAKAY
                      GestureDetector(
                        onTap: _processing ? null : _onValidateDeposit,
                        child: Container(
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFFE047), Color(0xFFFFB300)],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: const Color(0xFFFFF59D), width: 2.4),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: _processing
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(color: Color(0xFF06237A), strokeWidth: 3),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.verified_user_rounded, color: Color(0xFF06237A), size: 24),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Valide ak ${_selectedMethod == 'MONCASH' ? 'MonCash' : 'Natcash'}',
                                      style: const TextStyle(
                                        color: Color(0xFF06237A),
                                        fontSize: 17,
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentLogoCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String assetPath;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentLogoCard({
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF8E1), Color(0xFFFFE082)],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0A389E), Color(0xFF051D66)],
                ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? const Color(0xFFFFD11A) : const Color(0xFF64B5F6),
            width: selected ? 3 : 1.5,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: Colors.white,
                    border: Border.all(color: accentColor, width: 2),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 6, offset: const Offset(0, 3)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(assetPath, fit: BoxFit.cover),
                  ),
                ),
                if (selected)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Color(0xFF1DB954), shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 18),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                color: selected ? const Color(0xFF06237A) : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: selected ? const Color(0xFF0D47A1) : const Color(0xFFFFE047),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonCashPaymentPopup extends StatefulWidget {
  final String redirectUrl;
  final String orderId;
  final double amount;

  const _MonCashPaymentPopup({
    required this.redirectUrl,
    required this.orderId,
    required this.amount,
  });

  @override
  State<_MonCashPaymentPopup> createState() => _MonCashPaymentPopupState();
}

class _MonCashPaymentPopupState extends State<_MonCashPaymentPopup> {
  late final WebViewController _controller;
  bool _pageLoading = true;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _pageLoading = true);
          },
          onPageFinished: (url) {
            if (mounted) setState(() => _pageLoading = false);
            if (url.contains('/moncash/return') || url.contains('transactionId=')) {
              _verifyAndClose(silent: true);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.redirectUrl));
  }

  Future<void> _verifyAndClose({bool silent = false}) async {
    if (_verifying) return;
    setState(() => _verifying = true);
    try {
      await ApiClient().dio.post('/wallet/moncash/verify', data: {'orderId': widget.orderId});
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _verifying = false);
        if (!silent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(backgroundColor: const Color(0xFFB71C1C), content: Text(ApiClient.extractError(e))),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      backgroundColor: const Color(0xFF06237A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFFFD11A), width: 2.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.78,
          child: Column(
            children: [
              // TÈT POP-UP LA
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF0A389E), Color(0xFF051D66)]),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset('assets/images/payments/moncash.png', width: 32, height: 32, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pèman MonCash Sekirize',
                            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                          ),
                          Text(
                            'Montan: ${widget.amount.toInt()} HTG',
                            style: const TextStyle(color: Color(0xFFFFE047), fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),

              // PAJ DIGICEL SANDBOX ANDEDAN POP-UP LA
              Expanded(
                child: Stack(
                  children: [
                    WebViewWidget(controller: _controller),
                    if (_pageLoading)
                      const Center(child: CircularProgressIndicator(color: Color(0xFFFFD11A))),
                  ],
                ),
              ),

              // BOUTON KONFIMASYON ANBA POP-UP LA
              Container(
                padding: const EdgeInsets.all(10),
                color: const Color(0xFF051D66),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1DB954),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _verifying ? null : () => _verifyAndClose(silent: false),
                    icon: _verifying
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _verifying ? 'Ap verifye tranzaksyon an...' : 'Mwen fin antre PIN mwen — Konfime Depo a',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}