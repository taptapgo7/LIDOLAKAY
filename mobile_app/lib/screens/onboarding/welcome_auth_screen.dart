import 'package:flutter/material.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';

class WelcomeAuthScreen extends StatelessWidget {
  const WelcomeAuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF03144C),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/intro/welcome.png',
            fit: BoxFit.fill,
            width: double.infinity,
            height: double.infinity,
          ),
          // Zòn klik egzakteman sou bouton jòn "Konekte >"
          Positioned(
            top: size.height * 0.725,
            left: size.width * 0.10,
            right: size.width * 0.10,
            height: size.height * 0.082,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
              child: const SizedBox.expand(),
            ),
          ),
          // Zòn klik egzakteman sou bouton ble "Enskri >"
          Positioned(
            top: size.height * 0.822,
            left: size.width * 0.10,
            right: size.width * 0.10,
            height: size.height * 0.082,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                );
              },
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}