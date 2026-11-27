import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import 'deposit_screen.dart';
import 'cabins_screen.dart';
import 'withdraw_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  bool _showAllTransactions = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<WalletProvider>().fetchWallet();
        context.read<AuthProvider>().refreshProfile();
      }
    });
  }

  String _formatNumber(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(str[i]);
    }
    return buf.toString();
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final y = local.year.toString();
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/$y - $h:$min';
  }

  bool _isDepositType(String type) {
    final upper = type.toUpperCase();
    return upper.contains('DEPOSIT') || upper.contains('WIN') || upper.contains('BONUS') || upper.contains('CREDIT');
  }

  String _txTitle(TransactionModel tx) {
    final upper = tx.type.toUpperCase();
    if (upper.contains('DEPOSIT')) return 'Depo Pwen';
    if (upper.contains('WITHDRAW')) return 'Retrè Pwen';
    if (upper.contains('WIN')) return 'Gany Pati';
    if (upper.contains('STAKE') || upper.contains('BET')) return 'Miz Pati';
    if (upper.contains('BONUS')) return 'Bonis Pwen';
    return _isDepositType(tx.type) ? 'Depo Pwen' : 'Retrè Pwen';
  }

  @override
  Widget build(BuildContext context) {
    final wp = context.watch<WalletProvider>();
    final auth = context.watch<AuthProvider>();

    final balance = wp.wallet?.balance ?? auth.user?.wallet?.balance ?? 0.0;
    final allTxs = wp.transactions;
    final displayedTxs = _showAllTransactions ? allTxs : allTxs.take(3).toList();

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
              // 1. BA ANLÈ: RETOUNEN JÒN, LOGO LIDOLAKAY NAN MITAN, KLÒCH NOTIFIKASYON ADWAT
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CircleTopBtn(
                      icon: Icons.arrow_back_ios_new_rounded,
                      bgColors: const [Color(0xFFFFE047), Color(0xFFFFB300)],
                      iconColor: const Color(0xFF06237A),
                      borderColor: const Color(0xFFFFF59D),
                      onTap: () => Navigator.maybePop(context),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1565C0), Color(0xFF082D86)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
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
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC815),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Jwe • Amize • Pataje',
                            style: TextStyle(
                              color: Color(0xFF06237A),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _CircleTopBtn(
                      icon: Icons.notifications_rounded,
                      bgColors: const [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                      iconColor: Colors.white,
                      borderColor: const Color(0xFF90CAF9),
                      onTap: () => wp.fetchWallet(),
                    ),
                  ],
                ),
              ),

              // 2. KONTNI KI KA DEFILE PWÒP SAN OVERFLOW
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await wp.fetchWallet();
                    await auth.refreshProfile();
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // CAPSULE TIT "BOUS MWEN"
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0D47A1), Color(0xFF052275)],
                              ),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFFFD11A), size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'Bous Mwen',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        // KAT BALANS MWEN AN (BOUS BLE + PYÈS LÒ + MONTAN + "JWE PLIS, RANPÒTE PLIS !")
                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFE3F2FD), Color(0xFFFFFFFF), Color(0xFFE8F1FF)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // ILUSTRASYON BOUS BLE AK PYÈS LÒ
                              SizedBox(
                                width: 96,
                                height: 96,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 78,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [Color(0xFF2196F3), Color(0xFF0D47A1)],
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(color: const Color(0xFF90CAF9), width: 2),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.22),
                                            blurRadius: 6,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(Icons.stars_rounded, color: Color(0xFFFFD11A), size: 38),
                                    ),
                                    const Positioned(
                                      bottom: 2,
                                      left: 2,
                                      child: Icon(Icons.monetization_on_rounded, color: Color(0xFFFFB300), size: 30),
                                    ),
                                    const Positioned(
                                      bottom: 2,
                                      right: 2,
                                      child: Icon(Icons.monetization_on_rounded, color: Color(0xFFFFC815), size: 32),
                                    ),
                                    const Positioned(
                                      top: 2,
                                      right: 4,
                                      child: Icon(Icons.monetization_on_rounded, color: Color(0xFFFFD54F), size: 22),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 10),

                              // TÈKS BALANS MWEN AN + MONTAN + SLOGAN
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'Balans Mwen an',
                                      style: TextStyle(
                                        color: Color(0xFF072166),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            _formatNumber(balance),
                                            style: const TextStyle(
                                              color: Color(0xFF06237A),
                                              fontSize: 34,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'Pwen',
                                            style: TextStyle(
                                              color: Color(0xFF06237A),
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      height: 2,
                                      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [Colors.transparent, Color(0xFFFFB300), Colors.transparent],
                                        ),
                                      ),
                                    ),
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'Jwe plis, ranpòte plis !',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Color(0xFF0D3B8E),
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(Icons.star_rounded, color: Color(0xFFFFC815), size: 22),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // 2 GWO BOUTON KOULÈ: DEPO (VÈT) AK RETRÈ (ZORANJ/JÒN)
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFFFD11A),
                              side: const BorderSide(color: Color(0xFFFFD11A), width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CabinsScreen())),
                            icon: const Icon(Icons.storefront_rounded),
                            label: const Text('Kabin / Pwen Sèvis (Depo & Retrè)', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _BigWalletActionBtn(
                                title: 'Depo',
                                subtitle: 'Ajoute lajan nan bous ou',
                                icon: Icons.download_rounded,
                                colors: const [Color(0xFF39D353), Color(0xFF148A2B)],
                                borderColor: const Color(0xFFFFD11A),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const DepositScreen()),
                                  ).then((_) {
                                    wp.fetchWallet();
                                    auth.refreshProfile();
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BigWalletActionBtn(
                                title: 'Retrè',
                                subtitle: 'Retire lajan ou',
                                icon: Icons.upload_rounded,
                                colors: const [Color(0xFFFFD54F), Color(0xFFF57C00)],
                                borderColor: const Color(0xFFFFF59D),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const WithdrawScreen()),
                                  ).then((_) {
                                    wp.fetchWallet();
                                    auth.refreshProfile();
                                  });
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // SEKSYON: DÈNYE TRANZAKSYON YO + BOUTON "WÈ TOUT >"
                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F8FF),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF90CAF9), width: 1.6),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF1565C0), Color(0xFF072166)],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.access_time_filled_rounded, color: Colors.white, size: 17),
                                        SizedBox(width: 6),
                                        Text(
                                          'Dènye Tranzaksyon yo',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (allTxs.length > 3)
                                    GestureDetector(
                                      onTap: () => setState(() => _showAllTransactions = !_showAllTransactions),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0D47A1),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _showAllTransactions ? 'Mwens' : 'Wè Tout',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 16),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),

                              const SizedBox(height: 10),

                              if (wp.isLoading && allTxs.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 18),
                                  child: CircularProgressIndicator(color: Color(0xFF0D47A1)),
                                )
                              else if (displayedTxs.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 18),
                                  child: Text(
                                    'Ou poko gen okenn tranzaksyon nan bous ou.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Color(0xFF334E88), fontSize: 13.5, fontWeight: FontWeight.w700),
                                  ),
                                )
                              else
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: displayedTxs.length,
                                  separatorBuilder: (_, __) => const Divider(height: 12, color: Color(0xFFD6E4FF)),
                                  itemBuilder: (_, idx) {
                                    final tx = displayedTxs[idx];
                                    final isPlus = _isDepositType(tx.type);
                                    return Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: isPlus ? const Color(0xFF1DB954) : const Color(0xFFE53935),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.18),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            isPlus ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _txTitle(tx),
                                                style: const TextStyle(
                                                  color: Color(0xFF072166),
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              Text(
                                                _formatDate(tx.createdAt),
                                                style: const TextStyle(
                                                  color: Color(0xFF2B4C8C),
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          '${isPlus ? '+' : '-'} ${_formatNumber(tx.amount)} Pwen',
                                          style: TextStyle(
                                            color: isPlus ? const Color(0xFF148A2B) : const Color(0xFFD32F2F),
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // BANNYÈ ANBA A: "JERE BOUS OU AN POU PLIS PLEZI !"
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFF06237A)],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Icon(Icons.card_giftcard_rounded, color: Color(0xFFFF5252), size: 42),
                                  Positioned(
                                    bottom: -4,
                                    right: -6,
                                    child: Icon(Icons.monetization_on_rounded, color: Color(0xFFFFC815), size: 22),
                                  ),
                                ],
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Jere Bous ou an\npou plis plezi !',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFFFFE047),
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w900,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.star_rounded, color: Color(0xFFFFD11A), size: 36),
                            ],
                          ),
                        ),
                      ],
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

class _CircleTopBtn extends StatelessWidget {
  final IconData icon;
  final List<Color> bgColors;
  final Color iconColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _CircleTopBtn({
    required this.icon,
    required this.bgColors,
    required this.iconColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: bgColors),
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 3)),
          ],
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
    );
  }
}

class _BigWalletActionBtn extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final Color borderColor;
  final VoidCallback onTap;

  const _BigWalletActionBtn({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: borderColor, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 28),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2))],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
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