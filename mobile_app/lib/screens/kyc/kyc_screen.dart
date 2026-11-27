import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';
import 'live_selfie_kyc_screen.dart';

class KycScreen extends StatefulWidget {
  const KycScreen({super.key});

  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  String _docType = 'CIN';
  final _docNumController = TextEditingController();
  File? _idFrontFile;
  File? _selfieFile;
  bool _submitting = false;

  @override
  void dispose() {
    _docNumController.dispose();
    super.dispose();
  }

  Future<void> _pickIdDocument() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85);
    if (picked != null && mounted) {
      setState(() => _idFrontFile = File(picked.path));
    }
  }

  Future<void> _startAutomaticFaceScan() async {
    final File? capturedSelfie = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => const LiveSelfieKycScreen()),
    );
    if (capturedSelfie != null && mounted) {
      setState(() => _selfieFile = capturedSelfie);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selfi biyometrik la kaptire avèk siksè!')),
      );
    }
  }

  Future<void> _submitKyc() async {
    if (_docNumController.text.trim().isEmpty || _idFrontFile == null || _selfieFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ranpli nimewo pyès la, pran foto pyès la, epi fè verifikasyon vizaj la.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final formData = FormData.fromMap({
        'documentType': _docType,
        'documentNumber': _docNumController.text.trim(),
        'idFront': await MultipartFile.fromFile(_idFrontFile!.path),
        'selfie': await MultipartFile.fromFile(_selfieFile!.path),
      });

      await ApiClient().dio.post('/kyc/submit', data: formData);
      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dosye KYC ou a soumèt! Ekip Lido Lakay ap verifye l.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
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
                        'Verifikasyon Idantite (KYC 18+)',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFFFFD11A), fontSize: 19, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF041957).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estati kont ou: $status',
                        style: const TextStyle(color: Color(0xFFFFE047), fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Pou sekirite bous ou, konfòmite 18+, ak retrè MonCash / NatCash, soumèt pyès idantite w epi fè eskanè vizaj ou an dirèk.',
                        style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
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
                    labelText: 'Tip Pyès Idantite',
                    labelStyle: const TextStyle(color: Color(0xFFFFE047)),
                    filled: true,
                    fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'CIN', child: Text('Kat Idantite Nasyonal (CIN / NIF)')),
                    DropdownMenuItem(value: 'PASSPORT', child: Text('Paspò')),
                    DropdownMenuItem(value: 'DRIVER_LICENSE', child: Text('Pèmi Kondwi')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _docType = val);
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _docNumController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Nimewo Pyès Idantite a',
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFFFD11A), width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _pickIdDocument,
                  icon: const Icon(Icons.credit_card, color: Color(0xFFFFD11A)),
                  label: Text(_idFrontFile == null ? '1. Pran Foto Pyès Idantite a' : 'Pyès Idantite a Chwazi ✓'),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selfieFile == null ? const Color(0xFFFFC815) : const Color(0xFF1DB954),
                    foregroundColor: _selfieFile == null ? const Color(0xFF061E63) : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _startAutomaticFaceScan,
                  icon: const Icon(Icons.face_retouching_natural),
                  label: Text(
                    _selfieFile == null
                        ? '2. Demare Verifikasyon Vizaj Otomatik'
                        : 'Vizaj Verifye & Selfi Pran ✓',
                  ),
                ),
                if (_selfieFile != null) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(60),
                      child: Image.file(_selfieFile!, width: 110, height: 110, fit: BoxFit.cover),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC815),
                    foregroundColor: const Color(0xFF061E63),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: _submitting ? null : _submitKyc,
                  child: _submitting
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Soumèt Dosye KYC a', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
