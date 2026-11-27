import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/admin_constants.dart';
import '../../core/theme/admin_theme.dart';
import '../../providers/admin_kyc_provider.dart';

class KycReviewScreen extends StatefulWidget {
  const KycReviewScreen({super.key});

  @override
  State<KycReviewScreen> createState() => _KycReviewScreenState();
}

class _KycReviewScreenState extends State<KycReviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminKycProvider>().fetchKycs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final kp = context.watch<AdminKycProvider>();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Verifikasyon Dosye KYC (18+)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => kp.fetchKycs(),
                icon: const Icon(Icons.refresh),
                label: const Text('Actualize'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.builder(
              itemCount: kp.submissions.length,
              itemBuilder: (context, index) {
                final kyc = kp.submissions[index];
                final idImg = AdminConstants.resolveMediaUrl(kyc.idFrontUrl);
                final selfieImg = AdminConstants.resolveMediaUrl(kyc.selfieUrl);

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${kyc.userFullName} (${kyc.userPhone}) • ${kyc.documentType}: ${kyc.documentNumber}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Chip(label: Text(kyc.status)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (idImg.isNotEmpty)
                              Expanded(
                                child: Column(
                                  children: [
                                    const Text('Pyès Idantite'),
                                    const SizedBox(height: 6),
                                    Image.network(idImg, height: 160, fit: BoxFit.cover),
                                  ],
                                ),
                              ),
                            const SizedBox(width: 16),
                            if (selfieImg.isNotEmpty)
                              Expanded(
                                child: Column(
                                  children: [
                                    const Text('Selfie'),
                                    const SizedBox(height: 6),
                                    Image.network(selfieImg, height: 160, fit: BoxFit.cover),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (kyc.status == 'PENDING') ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.ludoGreen, foregroundColor: Colors.white),
                                onPressed: () => kp.reviewKyc(kyc.id, true),
                                icon: const Icon(Icons.check),
                                label: const Text('Apwouve KYC'),
                              ),
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: AdminTheme.ludoRed),
                                onPressed: () => kp.reviewKyc(kyc.id, false, reason: 'Dokiman yo pa klè oswa pa koresponn'),
                                icon: const Icon(Icons.close),
                                label: const Text('Refize'),
                              ),
                            ],
                          ),
                        ],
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