import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

const driverGreen = Color(0xFF138A52);

class DriverRegistrationPage extends StatefulWidget {
  const DriverRegistrationPage({super.key});

  @override
  State<DriverRegistrationPage> createState() =>
      _DriverRegistrationPageState();
}

class _DriverRegistrationPageState
    extends State<DriverRegistrationPage> {
  final nomController = TextEditingController();
  final telephoneController = TextEditingController();
  final photoController = TextEditingController();
  final identiteController = TextEditingController();
  final permisController = TextEditingController();
  final motoController = TextEditingController();
  final carteGriseController = TextEditingController();

  bool loading = false;

  Future<void> inscrireChauffeur() async {
    if (nomController.text.trim().isEmpty ||
        telephoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez saisir votre nom et téléphone.'),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      await Supabase.instance.client.from('drivers').insert({
        'full_name': nomController.text.trim(),
        'phone': telephoneController.text.trim(),
        'profile_photo': photoController.text.trim(),
        'id_document': identiteController.text.trim(),
        'driving_permit': permisController.text.trim(),
        'vehicle_photo': motoController.text.trim(),
        'vehicle_registration': carteGriseController.text.trim(),
        'approval_status': 'pending',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inscription envoyée. En attente de validation.'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    nomController.dispose();
    telephoneController.dispose();
    photoController.dispose();
    identiteController.dispose();
    permisController.dispose();
    motoController.dispose();
    carteGriseController.dispose();
    super.dispose();
  }

  Widget champ(String titre, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: titre,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inscription chauffeur'),
        backgroundColor: driverGreen,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Informations du chauffeur',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 18),
          champ('Nom complet', nomController),
          champ('Numéro de téléphone', telephoneController),
          const SizedBox(height: 10),
          const Text(
            'Documents du chauffeur',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 18),
          champ('Lien de la photo de profil', photoController),
          champ('Lien de la pièce d’identité', identiteController),
          champ('Lien du permis de conduire', permisController),
          champ('Lien de la photo de la moto', motoController),
          champ('Lien de la carte grise', carteGriseController),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: loading ? null : inscrireChauffeur,
            style: ElevatedButton.styleFrom(
              backgroundColor: driverGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
            child: Text(
              loading ? 'Envoi en cours...' : 'Envoyer mon inscription',
            ),
          ),
        ],
      ),
    );
  }
}
