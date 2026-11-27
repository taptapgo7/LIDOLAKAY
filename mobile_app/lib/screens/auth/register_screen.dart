import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/world_countries.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../providers/auth_provider.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String phone;
  const RegisterScreen({super.key, this.phone = ''});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _fullNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  late final TextEditingController _phoneCtrl;
  final _cityCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  CountryInfo _selectedCountry = kWorldCountries.first;
  DateTime? _birthDate;
  File? _avatarFile;
  bool _obscurePwd = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _phoneCtrl = TextEditingController(text: widget.phone);
    _loadReferralFromLinkOrStorage();
  }

  Future<void> _loadReferralFromLinkOrStorage() async {
    final fromQuery = Uri.base.queryParameters['ref']?.trim().toUpperCase();
    if (fromQuery != null && fromQuery.isNotEmpty) {
      await SecureStorageService.savePendingReferralCode(fromQuery);
      if (mounted && _referralCtrl.text.trim().isEmpty) {
        setState(() => _referralCtrl.text = fromQuery);
      }
      return;
    }
    final saved = await SecureStorageService.getPendingReferralCode();
    if (saved != null && saved.trim().isNotEmpty && mounted && _referralCtrl.text.trim().isEmpty) {
      setState(() => _referralCtrl.text = saved.trim().toUpperCase());
    }
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 800);
    if (picked != null && mounted) {
      setState(() => _avatarFile = File(picked.path));
    }
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final chosen = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 20, 1, 1),
      firstDate: DateTime(1940, 1, 1),
      lastDate: DateTime(now.year - 18, 12, 31),
    );
    if (chosen != null && mounted) {
      setState(() => _birthDate = chosen);
    }
  }

  Future<void> _openCountryPicker() async {
    String search = '';
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF041957),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = kWorldCountries.where((c) {
              final q = search.trim().toLowerCase();
              if (q.isEmpty) return true;
              return c.name.toLowerCase().contains(q) || c.dialCode.contains(q);
            }).toList();

            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.78,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Chwazi Peyi Ou (197 Peyi)',
                      style: TextStyle(color: Color(0xFFFFD11A), fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      style: const TextStyle(color: Colors.white),
                      onChanged: (v) => setModalState(() => search = v),
                      decoration: InputDecoration(
                        hintText: 'Chèche peyi oswa kòd telefòn (+509, +1, +33...)',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(Icons.search, color: Color(0xFFFFD11A)),
                        filled: true,
                        fillColor: const Color(0xFF031244),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final c = filtered[i];
                          return ListTile(
                            leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                            title: Text(c.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            subtitle: Text('Kòd: ${c.dialCode}', style: const TextStyle(color: Colors.white70)),
                            trailing: _selectedCountry.name == c.name
                                ? const Icon(Icons.check_circle, color: Color(0xFFFFC815))
                                : null,
                            onTap: () {
                              setState(() {
                                _selectedCountry = c;
                              });
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitRegister() async {
    final fullName = _fullNameCtrl.text.trim();
    final username = _usernameCtrl.text.trim().toLowerCase();
    final email = _emailCtrl.text.trim().toLowerCase();
    final rawPhone = _phoneCtrl.text.trim();
    final country = _selectedCountry.name.trim();
    final city = _cityCtrl.text.trim();
    final address = _addressCtrl.text.trim();
    final referralCode = _referralCtrl.text.trim().toUpperCase();
    final password = _passwordCtrl.text;
    final pin = _pinCtrl.text.trim();

    if (fullName.isEmpty ||
        username.isEmpty ||
        email.isEmpty ||
        rawPhone.isEmpty ||
        _birthDate == null ||
        country.isEmpty ||
        city.isEmpty ||
        password.isEmpty ||
        pin.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ranpli tout chan obligatwa yo (Dat nesans, Peyi, Vil, Telefòn, PIN 4 chif)')),
      );
      return;
    }

    final formattedPhone = rawPhone.startsWith('+') ? rawPhone : '${_selectedCountry.dialCode}$rawPhone';

    setState(() => _loading = true);
    try {
      String? uploadedAvatarUrl;
      if (_avatarFile != null) {
        final formData = FormData.fromMap({
          'avatar': await MultipartFile.fromFile(_avatarFile!.path, filename: 'avatar.jpg'),
        });
        final upRes = await ApiClient().dio.post('/auth/upload-avatar', data: formData);
        uploadedAvatarUrl = upRes.data['data']?['avatarUrl']?.toString();
      }

      final res = await ApiClient().dio.post('/auth/register-account', data: {
        'fullName': fullName,
        'username': username,
        'email': email,
        'phone': formattedPhone,
        'countryCode': _selectedCountry.dialCode,
        'birthDate': _birthDate!.toIso8601String(),
        'country': country,
        'city': city,
        if (address.isNotEmpty) 'address': address,
        if (referralCode.isNotEmpty) 'referralCode': referralCode,
        if (uploadedAvatarUrl != null) 'avatarUrl': uploadedAvatarUrl,
        'password': password,
        'pin': pin,
      });

      final data = res.data['data'];
      await SecureStorageService.saveTokens(
        accessToken: data['token'].toString(),
        refreshToken: data['refreshToken'].toString(),
      );
      await SecureStorageService.saveAppLockPin(pin);

      if (!mounted) return;
      await context.read<AuthProvider>().refreshProfile();
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => VerifyEmailScreen(email: email)),
        (_) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final birthLabel = _birthDate == null
        ? 'Chwazi Dat Nesans Ou (18+)'
        : 'Dat Nesans: ${DateFormat('dd/MM/yyyy').format(_birthDate!)}';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B46C8), Color(0xFF03175E)],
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
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                    ),
                    const Expanded(
                      child: Text(
                        'Kreye Kont LidoLakay',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFFFFD11A)),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 10),

                Center(
                  child: GestureDetector(
                    onTap: _pickAvatar,
                    child: Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                          ),
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: const Color(0xFF041957),
                            backgroundImage: _avatarFile != null ? FileImage(_avatarFile!) : null,
                            child: _avatarFile == null
                                ? const Icon(Icons.person_add_alt_1_rounded, size: 38, color: Colors.white70)
                                : null,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(color: Color(0xFFFFC815), shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt_rounded, size: 18, color: Color(0xFF061E63)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ajoute foto pwofil ou',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 14),

                _inputField(controller: _fullNameCtrl, label: 'Non Konplè', icon: Icons.person_outline),
                const SizedBox(height: 11),
                _inputField(controller: _usernameCtrl, label: 'Non Itilizatè (ex: rayevens)', icon: Icons.alternate_email),
                const SizedBox(height: 11),
                _inputField(
                  controller: _emailCtrl,
                  label: 'Adrès Imèl (OTP ap voye sou li)',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 11),

                GestureDetector(
                  onTap: _openCountryPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                    decoration: BoxDecoration(
                      color: const Color(0xFF041957).withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white38),
                    ),
                    child: Row(
                      children: [
                        Text(_selectedCountry.flag, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Peyi: ${_selectedCountry.name} (${_selectedCountry.dialCode})',
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down, color: Color(0xFFFFD11A)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 11),

                _inputField(
                  controller: _phoneCtrl,
                  label: 'Nimewo Telefòn (${_selectedCountry.dialCode} / lokal peyi ou)',
                  icon: Icons.phone_android,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 11),

                _inputField(
                  controller: _cityCtrl,
                  label: 'Vil kote w ap viv',
                  icon: Icons.location_city,
                ),
                if (_selectedCountry.cities.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _selectedCountry.cities.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, idx) {
                        final cityName = _selectedCountry.cities[idx];
                        return ChoiceChip(
                          label: Text(cityName, style: const TextStyle(fontSize: 12)),
                          selected: _cityCtrl.text.trim().toLowerCase() == cityName.toLowerCase(),
                          selectedColor: const Color(0xFFFFC815),
                          backgroundColor: const Color(0xFF041957),
                          labelStyle: TextStyle(
                            color: _cityCtrl.text.trim().toLowerCase() == cityName.toLowerCase()
                                ? const Color(0xFF061E63)
                                : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setState(() => _cityCtrl.text = cityName),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 11),

                _inputField(
                  controller: _addressCtrl,
                  label: 'Adrès kote w rete (Ri, Katye, Avni...)',
                  icon: Icons.home_outlined,
                ),
                const SizedBox(height: 11),

                GestureDetector(
                  onTap: _pickBirthDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF041957).withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white38),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cake_outlined, color: Color(0xFFFFD11A)),
                        const SizedBox(width: 12),
                        Text(
                          birthLabel,
                          style: TextStyle(
                            color: _birthDate == null ? Colors.white70 : Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 11),

                _inputField(
                  controller: _referralCtrl,
                  label: 'Kòd Parenaj (opsyonèl)',
                  icon: Icons.card_giftcard_outlined,
                ),
                const SizedBox(height: 11),

                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePwd,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Modpas Koneksyon (omwen 6 karaktè)',
                    labelStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFFFFD11A)),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePwd ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                      onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 11),

                _inputField(
                  controller: _pinCtrl,
                  label: 'Kòd PIN 4 Chif (Pou klete aplikasyon an)',
                  icon: Icons.phonelink_lock_rounded,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                ),
                const SizedBox(height: 18),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC815),
                    foregroundColor: const Color(0xFF061E63),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: _loading ? null : _submitRegister,
                  child: _loading
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Kreye Kont Mwen', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                  },
                  child: const Text(
                    'Ou gen yon kont deja? Konekte ak Imèl oswa Non Itilizatè',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: const Color(0xFFFFD11A)),
        filled: true,
        fillColor: const Color(0xFF041957).withValues(alpha: 0.75),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
