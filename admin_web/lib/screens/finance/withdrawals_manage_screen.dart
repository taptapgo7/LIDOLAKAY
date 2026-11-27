import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/admin_theme.dart';
import '../../providers/admin_finance_provider.dart';

class WithdrawalsManageScreen extends StatefulWidget {
  const WithdrawalsManageScreen({super.key});

  @override
  State<WithdrawalsManageScreen> createState() => _WithdrawalsManageScreenState();
}

class _WithdrawalsManageScreenState extends State<WithdrawalsManageScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminFinanceProvider>().fetchTransactions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final fp = context.watch<AdminFinanceProvider>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Istorik Retrè Otomatik', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => fp.fetchTransactions(),
                icon: const Icon(Icons.refresh),
                label: const Text('Actualize'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.builder(
              itemCount: fp.withdrawals.length,
              itemBuilder: (context, index) {
                final tx = fp.withdrawals[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      '${tx.userFullName} - ${tx.amount.toStringAsFixed(0)} HTG (${tx.method})',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Voye sou: ${tx.targetPhone ?? tx.userPhone} - ${DateFormat('dd/MM/yyyy HH:mm').format(tx.createdAt)}',
                    ),
                    trailing: Chip(
                      label: Text(tx.status == 'PENDING' ? 'OTOMATIK' : tx.status),
                      backgroundColor: tx.status == 'REJECTED' ? AdminTheme.ludoRed : AdminTheme.ludoGreen,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}