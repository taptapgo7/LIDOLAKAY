import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';

class ForgotPinScreen extends StatefulWidget {
  final String phone;
  final String initialMode; // 'PIN' or 'PASSWORD'
  const ForgotPinScreen({super.key, this.phone = '', this.initialMode = 'PIN'});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  late final TextEditingController _identifierCtrl;
  final _codeCtrl = TextEditingController();
  final _newSecretCtrl = TextEditingController();
  late String _mode;
  bool _codeSent = false;
  bool _loading = false;
  String? _infoMsg;

  @override
  void initState() {
    super.initState();
    _identifierCtrl = TextEditingController(text: widget.phone);
    _mode = widget.initialMode == 'PASSWORD' ? 'PASSWORD' : 'PIN';
  }

  Future<void> _requestCode() async {
    final identifier = _identifierCtrl.text.trim();
    if (identifier.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Antre adrès imèl ou oswa non itilizatè ou')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final endpoint = _mode == 'PASSWORD' ? '/auth/forgot-password/request' : '/auth/forgot-pin/request';
      final res = await ApiClient().dio.post(endpoint, data: {'identifier': identifier});
      final data = res.data['data'];
      if (mounted) {
        setState(() {
          _codeSent = true;
          final devCode = data['devResetCode'];
          _infoMsg =
              'Kòd OTP 6 chif la voye sou imèl ${data['maskedEmail'] ?? identifier}.${devCode != null ? ' (Kòd Tès: $devCode)' : ''}';
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _confirmReset() async {
    final identifier = _identifierCtrl.text.trim();
    final code = _codeCtrl.text.trim();
    final secret = _newSecretCtrl.text.trim();

    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Antre kòd OTP 6 chif ou resevwa sou imèl la')));
      return;
    }
    if (_mode == 'PIN' && !RegExp(r'^\d{4,6}$').hasMatch(secret)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nouvo kòd PIN lan dwe gen 4 a 6 chif')));
      return;
    }
    if (_mode == 'PASSWORD' && secret.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nouvo modpas la dwe gen omwen 6 karaktè')));
      return;
    }

    setState(() => _loading = true);
    try {
      if (_mode == 'PASSWORD') {
        await ApiClient().dio.post('/auth/forgot-password/confirm', data: {
          'identifier': identifier,
          'code': code,
          'newPassword': secret,
        });
      } else {
        await ApiClient().dio.post('/auth/forgot-pin/confirm', data: {
          'identifier': identifier,
          'code': code,
          'newPin': secret,
        });
      }
      if (!mounted) return;
      final label = _mode == 'PASSWORD' ? 'Nouvo modpas ou an anrejistre!' : 'Nouvo kòd PIN ou an anrejistre!';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(label)));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isPassword = _mode == 'PASSWORD';
    return Scaffold(
      appBar: AppBar(title: Text(isPassword ? 'Bliye Modpas (OTP Imèl)' : 'Bliye Kòd PIN (OTP Imèl)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'PIN', label: Text('Bliye Kòd PIN')),
                ButtonSegment(value: 'PASSWORD', label: Text('Bliye Modpas')),
              ],
              selected: {_mode},
              onSelectionChanged: (val) {
                setState(() {
                  _mode = val.first;
                  _codeSent = false;
                  _infoMsg = null;
                  _newSecretCtrl.clear();
                });
              },
            ),
            const SizedBox(height: 18),
            Text(
              isPassword
                  ? 'N ap voye yon kòd OTP 6 chif sou imèl kont ou an pou w ka kreye yon nouvo modpas.'
                  : 'N ap voye yon kòd OTP 6 chif sou imèl kont ou an pou w ka kreye yon nouvo kòd PIN.',
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _identifierCtrl,
              decoration: const InputDecoration(
                labelText: 'Adrès Imèl oswa Non Itilizatè',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            if (!_codeSent)
              ElevatedButton(
                onPressed: _loading ? null : _requestCode,
                child: _loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Voye Kòd OTP sou Imèl'),
              )
            else ...[
              if (_infoMsg != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(_infoMsg!, style: const TextStyle(color: AppTheme.ludoGreen, fontWeight: FontWeight.bold)),
                ),
              TextField(
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'Kòd OTP 6 chif ou resevwa sou imèl', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _newSecretCtrl,
                keyboardType: isPassword ? TextInputType.text : TextInputType.number,
                obscureText: true,
                maxLength: isPassword ? 64 : 6,
                decoration: InputDecoration(
                  labelText: isPassword ? 'Nouvo Modpas (omwen 6 karaktè)' : 'Nouvo Kòd PIN (4 a 6 chif)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _loading ? null : _confirmReset,
                child: _loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(isPassword ? 'Anrejistre Nouvo Modpas la' : 'Anrejistre Nouvo Kòd PIN nan'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
