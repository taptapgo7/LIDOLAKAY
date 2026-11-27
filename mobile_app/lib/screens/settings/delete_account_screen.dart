import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../auth/phone_check_screen.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _pinController = TextEditingController();

  Future<void> _confirmDelete() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.deleteAccount(_pinController.text.trim());
    if (!mounted) {
      return;
    }
    if (ok) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const PhoneCheckScreen()), (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.error ?? 'Pa ka efase kont lan')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Siprime Kont Mwen')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.delete_forever, size: 70, color: AppTheme.ludoRed),
            const SizedBox(height: 16),
            const Text(
              'Aksyon sa a definitif',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.ludoRed),
            ),
            const SizedBox(height: 10),
            const Text(
              'Si ou efase kont ou, ou p ap ka rekipere pwofil ou ni istorik ou ankò. Asire w ou deja retire tout kòb ki sou bous ou anvan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _pinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'Antre Kòd PIN ou pou konfime',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.ludoRed, foregroundColor: Colors.white),
              onPressed: auth.isLoading ? null : _confirmDelete,
              child: const Text('Efase Kont Mwen Nèt'),
            ),
          ],
        ),
      ),
    );
  }
}