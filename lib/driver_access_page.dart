import 'package:flutter/material.dart';
import 'driver_login_page.dart';
import 'driver_registration_page.dart';

class DriverAccessPage extends StatelessWidget {
  const DriverAccessPage({super.key});

  static const green = Color(0xFF138A52);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace chauffeur'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.motorcycle,
              size: 85,
              color: green,
            ),
            const SizedBox(height: 20),
            const Text(
              'Bienvenue dans TICHAP',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Accédez à votre espace chauffeur ou inscrivez-vous pour rejoindre notre équipe.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 35),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.login),
                label: const Text('DÉJÀ INSCRIT ? SE CONNECTER'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverLoginPage(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.person_add),
                label: const Text('NOUVEAU CHAUFFEUR ? S’INSCRIRE'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverRegistrationPage(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

