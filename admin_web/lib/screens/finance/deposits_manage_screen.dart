import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/admin_constants.dart';
import '../../core/theme/admin_theme.dart';
import '../../providers/admin_finance_provider.dart';

class DepositsManageScreen extends StatefulWidget {
  const DepositsManageScreen({super.key});

  @override
  State<DepositsManageScreen> createState() => _DepositsManageScreenState();
}

class _DepositsManageScreenState extends State<DepositsManageScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminFinanceProvider>().fetchTransactions();
    });
  }

  void _showProofDialog(String imageUrl, String userName, double amount, String refId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminTheme.cardNavy,
        title: Text('Detay Depo - $userName (${amount.toStringAsFixed(0)} HTG)'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('ID Tranzaksyon: $refId', style: const TextStyle(color: AdminTheme.goldPrimary, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  height: 360,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Pa ka chaje imaj prèv la.'),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fèmen'),
          ),
        ],
      ),
    );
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
              const Text('Istorik Depo Otomatik', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => fp.fetchTransactions(),
                icon: const Icon(Icons.refresh),
                label: const Text('Aktyalize'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: fp.isLoading && fp.deposits.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: fp.deposits.length,
                    itemBuilder: (context, index) {
                      final tx = fp.deposits[index];
                      final proofUrl = AdminConstants.resolveMediaUrl(tx.proofImageUrl);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: tx.method == 'MONCASH' ? AdminTheme.ludoRed : AdminTheme.ludoBlue,
                            child: Text(tx.method[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                          title: Text(
                            '${tx.userFullName} (${tx.userPhone}) - ${tx.amount.toStringAsFixed(0)} HTG',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Metòd: ${tx.method} - Ref ID: ${tx.externalRef ?? 'N/A'} - ${DateFormat('dd/MM/yyyy HH:mm').format(tx.createdAt)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (proofUrl.isNotEmpty) ...[
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AdminTheme.goldPrimary,
                                    side: const BorderSide(color: AdminTheme.goldPrimary),
                                  ),
                                  onPressed: () => _showProofDialog(proofUrl, tx.userFullName, tx.amount, tx.externalRef ?? 'N/A'),
                                  icon: const Icon(Icons.image_outlined, size: 18),
                                  label: const Text('Gade Prèv la'),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Chip(
                                label: Text(tx.status == 'PENDING' ? 'OTOMATIK' : tx.status),
                                backgroundColor: tx.status == 'REJECTED' ? AdminTheme.ludoRed : AdminTheme.ludoGreen,
                              ),
                            ],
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