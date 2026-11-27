import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/admin_api_client.dart';
import '../../core/theme/admin_theme.dart';
import '../../providers/admin_dashboard_provider.dart';

class PaymentAccountsScreen extends StatefulWidget {
  const PaymentAccountsScreen({super.key});

  @override
  State<PaymentAccountsScreen> createState() => _PaymentAccountsScreenState();
}

class _PaymentAccountsScreenState extends State<PaymentAccountsScreen> {
  final _mcNameCtrl = TextEditingController();
  final _mcPhoneCtrl = TextEditingController();
  final _ncNameCtrl = TextEditingController();
  final _ncPhoneCtrl = TextEditingController();
  String _smsProvider = 'FIREBASE';
  bool _savingSms = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final dp = context.read<AdminDashboardProvider>();
      await dp.fetchPaymentConfigs();
      for (final c in dp.paymentConfigs) {
        if (c['method'] == 'MONCASH') {
          _mcNameCtrl.text = c['accountName']?.toString() ?? '';
          _mcPhoneCtrl.text = c['accountPhone']?.toString() ?? '';
        } else if (c['method'] == 'NATCASH') {
          _ncNameCtrl.text = c['accountName']?.toString() ?? '';
          _ncPhoneCtrl.text = c['accountPhone']?.toString() ?? '';
        }
      }
      try {
        final res = await AdminApiClient().dio.get('/admin/sms-provider');
        if (mounted) {
          setState(() => _smsProvider = res.data['data']['provider']?.toString() ?? 'FIREBASE');
        }
      } catch (_) {}
    });
  }

  Future<void> _updateSmsProvider(String value) async {
    setState(() {
      _smsProvider = value;
      _savingSms = true;
    });
    try {
      await AdminApiClient().dio.post('/admin/sms-provider', data: {'provider': value});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Founisè SMS OTP chanje an: ${value == 'FIREBASE' ? 'Firebase SMS' : 'Vonage / Twilio API'}')),
        );
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _savingSms = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dp = context.read<AdminDashboardProvider>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: ListView(
        children: [
          const Text('Paramèt Sèvis SMS OTP & Resepsyon Lajan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AdminTheme.cardNavy,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AdminTheme.goldPrimary),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Founisè SMS Verifikasyon OTP (Baskile an 1 Klik)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AdminTheme.goldPrimary),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Chwazi Firebase SMS pa defo. Si Firebase ta bloke oswa gen reta ak yon operatè, baskile sou Vonage / Twilio imedyatman.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Firebase Phone SMS (Pa Defo)'),
                      selected: _smsProvider == 'FIREBASE',
                      selectedColor: AdminTheme.ludoGreen,
                      onSelected: _savingSms ? null : (_) => _updateSmsProvider('FIREBASE'),
                    ),
                    const SizedBox(width: 12),
                    ChoiceChip(
                      label: const Text('Vonage / Twilio API (Sekou)'),
                      selected: _smsProvider == 'BACKEND',
                      selectedColor: AdminTheme.ludoBlue,
                      onSelected: _savingSms ? null : (_) => _updateSmsProvider('BACKEND'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _accountBox('MONCASH', AdminTheme.ludoRed, _mcNameCtrl, _mcPhoneCtrl, () async {
            await dp.savePaymentConfig('MONCASH', _mcNameCtrl.text.trim(), _mcPhoneCtrl.text.trim());
            if (!context.mounted) {
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kont MonCash mete ajou!')));
          }),
          const SizedBox(height: 20),
          _accountBox('NATCASH', AdminTheme.ludoBlue, _ncNameCtrl, _ncPhoneCtrl, () async {
            await dp.savePaymentConfig('NATCASH', _ncNameCtrl.text.trim(), _ncPhoneCtrl.text.trim());
            if (!context.mounted) {
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kont Natcash mete ajou!')));
          }),
        ],
      ),
    );
  }

  Widget _accountBox(
    String label,
    Color color,
    TextEditingController nameCtrl,
    TextEditingController phoneCtrl,
    VoidCallback onSave,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminTheme.cardNavy,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 12),
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Non Kont lan', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Nimewo Telefòn Resepsyon an', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          ElevatedButton(onPressed: onSave, child: Text('Anrejistre $label')),
        ],
      ),
    );
  }
}