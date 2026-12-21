import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart';

class ClientAccessPage extends StatefulWidget {
  final Widget? destination;
  const ClientAccessPage({super.key, this.destination});

  @override
  State<ClientAccessPage> createState() => _ClientAccessPageState();
}

class _ClientAccessPageState extends State<ClientAccessPage> {
  final nomController = TextEditingController();
  final telephoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool inscription = true;
  bool loading = false;

  Future<void> continuer() async {
    final nom = nomController.text.trim();
    final telephone = telephoneController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.length < 6 ||
        (inscription && (nom.isEmpty || telephone.isEmpty))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir correctement tous les champs.'),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final auth = Supabase.instance.client.auth;

      if (inscription) {
        final response = await auth.signUp(
          email: email,
          password: password,
          data: {
            'full_name': nom,
            'phone': telephone,
            'role': 'client',
          },
        );

        if (response.session == null) {
          if (!mounted) return;
          setState(() => inscription = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Compte créé. Vérifiez votre e-mail pour confirmer '
                'votre inscription, puis connectez-vous.',
              ),
              duration: Duration(seconds: 6),
            ),
          );
          return;
        }
      } else {
        await auth.signInWithPassword(
          email: email,
          password: password,
        );
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => widget.destination ?? const MotoPage()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nomController.dispose();
    telephoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace client TICHAP'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.person, size: 65, color: green),
          const SizedBox(height: 15),
          Text(
            inscription ? 'Créer mon compte' : 'Connexion client',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),
          if (inscription) ...[
            TextField(
              controller: nomController,
              decoration: const InputDecoration(
                labelText: 'Nom complet',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: telephoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Numéro de téléphone',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
            ),
            const SizedBox(height: 15),
          ],
          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Adresse e-mail',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.email),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mot de passe (6 caractères minimum)',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.lock),
            ),
          ),
          const SizedBox(height: 25),
          FilledButton(
            onPressed: loading ? null : continuer,
            style: FilledButton.styleFrom(
              backgroundColor: green,
              padding: const EdgeInsets.all(16),
            ),
            child: Text(
              loading
                  ? 'Veuillez patienter...'
                  : inscription
                      ? 'Créer mon compte'
                      : 'Me connecter',
            ),
          ),
          TextButton(
            onPressed: loading
                ? null
                : () => setState(() => inscription = !inscription),
            child: Text(
              inscription
                  ? 'J’ai déjà un compte : me connecter'
                  : 'Je n’ai pas de compte : m’inscrire',
            ),
          ),
        ],
      ),
    );
  }
}
