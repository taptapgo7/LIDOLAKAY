import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';
import '../home/lobby_screen.dart';

class KycVerificationScreen extends StatefulWidget {
  final bool isOnboardingFlow;

  const KycVerificationScreen({super.key, this.isOnboardingFlow = false});

  @override
  State<KycVerificationScreen> createState() => _KycVerificationScreenState();
}

class _KycVerificationScreenState extends State<KycVerificationScreen> {
  final _docNumberController = TextEditingController();
  String _docType = 'CIN';
  File? _idFrontFile;
  File? _selfieFile;
  bool _submitting = false;

  @override
  void dispose() {
    _docNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isIdFront) async {
    final picker = ImagePicker();
    final source = isIdFront ? ImageSource.gallery : ImageSource.camera;
    final picked = await picker.pickImage(source: source, imageQuality: 80);
    if (picked != null && mounted) {
      setState(() {
        if (isIdFront) {
          _idFrontFile = File(picked.path);
        } else {
          _selfieFile = File(picked.path);
        }
      });
    }
  }

  Future<void> _submitKyc() async {
    if (_docNumberController.text.trim().length < 4) {
      _msg('Antre nimewo kat idantite w oswa paspò w.');
      return;
    }
    if (_idFrontFile == null || _selfieFile == null) {
      _msg('Ou dwe mete foto pyès idantite w ak selfi a.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final form = FormData.fromMap({
        'documentType': _docType,
        'documentNumber': _docNumberController.text.trim(),
        'idFront': await MultipartFile.fromFile(_idFrontFile!.path),
        'selfie': await MultipartFile.fromFile(_selfieFile!.path),
      });
      await ApiClient().dio.post('/kyc/submit', data: form);
      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile();
      if (!mounted) return;
      _msg('Dosye KYC ou voye avèk siksè! Ekip nou an ap verifye l rapid.');
      if (widget.isOnboardingFlow) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LobbyScreen()), (_) => false);
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      _msg(ApiClient.extractError(e));
    }
    if (mounted) setState(() => _submitting = false);
  }

  void _msg(String t) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final status = user?.kycStatus ?? 'NOT_SUBMITTED';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D6EFD), Color(0xFF0648C7), Color(0xFF032888)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFFFFD11A)),
                    ),
                    const Expanded(
                      child: Text(
                        'Verifikasyon Idantite (KYC)',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFFFFD11A), fontSize: 19, fontWeight: FontWeight.w900),
                      ),
                    ),
                    if (widget.isOnboardingFlow)
                      TextButton(
                        onPressed: () {
                          Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LobbyScreen()), (_) => false);
                        },
                        child: const Text('Pita', style: TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.bold)),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF041957).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFD11A).withValues(alpha: 0.7)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user, color: Color(0xFFFFD11A), size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          status == 'APPROVED'
                              ? 'Kont ou deja verifye! Ou ka fè retrè nenpòt lè.'
                              : status == 'PENDING'
                                  ? 'Dosye w la an kou verifikasyon pa ekip nou an.'
                                  : 'Pou sekirite kòb ou ak lalwa 18+, verifye idantite w pou debloke retrè MonCash / NatCash.',
                          style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: _docType,
                  dropdownColor: const Color(0xFF041957),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Tip Dokiman',
                    labelStyle: const TextStyle(color: Color(0xFFFFE047)),
                    filled: true,
                    fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'CIN', child: Text('Kat Idantite Nasyonal (CIN)')),
                    DropdownMenuItem(value: 'PASSPORT', child: Text('Paspò')),
                    DropdownMenuItem(value: 'DRIVER_LICENSE', child: Text('Pèmi Kondwi')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _docType = v);
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _docNumberController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Nimewo Dokiman an',
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 18),
                _buildPhotoBox(
                  title: '1. Foto Pyès Idantite (Devan)',
                  file: _idFrontFile,
                  icon: Icons.badge_outlined,
                  onTap: () => _pickImage(true),
                ),
                const SizedBox(height: 14),
                _buildPhotoBox(
                  title: '2. Selfi kote w kenbe Pyès la',
                  file: _selfieFile,
                  icon: Icons.face_retouching_natural,
                  onTap: () => _pickImage(false),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC815),
                    foregroundColor: const Color(0xFF061E63),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: (_submitting || status == 'APPROVED' || status == 'PENDING') ? null : _submitKyc,
                  child: _submitting
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Soumèt Dosye KYC Mwen', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoBox({required String title, required File? file, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFFD11A).withValues(alpha: 0.6)),
          color: const Color(0xFF041957).withValues(alpha: 0.65),
        ),
        child: file != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Image.file(file, fit: BoxFit.cover, width: double.infinity),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 40, color: const Color(0xFFFFD11A)),
                  const SizedBox(height: 8),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                  const Text('Klike pou pran oswa chwazi foto', style: TextStyle(fontSize: 12, color: Colors.white70)),
                ],
              ),
      ),
    );
  }
}
