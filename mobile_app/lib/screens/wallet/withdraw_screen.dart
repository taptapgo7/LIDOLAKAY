import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../profile/kyc_verification_screen.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  String _method = 'MONCASH';
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _phoneController.text = user.phone;
    }
  }

  Future<void> _submitWithdraw() async {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount < 25 || amount > 25000) {
      _msg('Montan retrè a dwe ant 25 HTG ak 25,000 HTG');
      return;
    }
    if (_phoneController.text.trim().length < 8) {
      _msg('Antre nimewo $_method pou resevwa kòb la');
      return;
    }

    final wp = context.read<WalletProvider>();
    final ok = await wp.submitWithdrawal(
      method: _method,
      amount: amount,
      targetPhone: _phoneController.text.trim(),
    );

    if (!mounted) {
      return;
    }

    if (ok) {
      _msg('Demann retrè w la anrejistre! N ap voye kòb la rapid.');
      Navigator.pop(context);
    } else {
      _msg(wp.error ?? 'Erè pandan retrè a');
    }
  }

  void _msg(String t) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final wp = context.watch<WalletProvider>();
    final isKycApproved = user?.kycStatus == 'APPROVED';

    return Scaffold(
      appBar: AppBar(title: const Text('Retire Kòb Mwen')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: !isKycApproved
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.lock_person, size: 72, color: AppTheme.goldPrimary),
                  const SizedBox(height: 16),
                  const Text(
                    'Verifikasyon KYC Obligatwa',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Pou sekirite bous ou, ou dwe soumèt pyès idantite w (KYC) epi resevwa apwobasyon anvan ou retire kòb.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const KycVerificationScreen()));
                    },
                    child: const Text('Verifye Idantite Mwen Kounye a'),
                  ),
                ],
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('MonCash')),
                            selected: _method == 'MONCASH',
                            selectedColor: AppTheme.ludoRed,
                            onSelected: (_) => setState(() => _method = 'MONCASH'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Natcash')),
                            selected: _method == 'NATCASH',
                            selectedColor: AppTheme.ludoBlue,
                            onSelected: (_) => setState(() => _method = 'NATCASH'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Montan pou retire (25 - 25,000 HTG)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Nimewo $_method Resepsyon an',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: wp.isLoading ? null : _submitWithdraw,
                      child: wp.isLoading
                          ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Voye Demann Retrè'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}