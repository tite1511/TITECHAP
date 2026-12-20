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

  bool loading = false;
  final ImagePicker picker = ImagePicker();
  final Map<String, XFile?> fichiers = {
    'photo': null,
    'identite': null,
    'permis': null,
    'moto': null,
    'carte_grise': null,
  };

  Future<String?> envoyerPhoto(String cle) async {
    final image = fichiers[cle];
    if (image == null) return null;
    final extension = image.name.contains(".") ? image.name.split(".").last : "jpg";
    final chemin = "drivers/${DateTime.now().microsecondsSinceEpoch}_${cle}.${extension}";
    await Supabase.instance.client.storage.from("documents-chauffeurs").upload(chemin, File(image.path));
    return chemin;
  }

  Future<void> choisirPhoto(String cle) async {
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null && mounted) setState(() => fichiers[cle] = image);
  }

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
      final photo = await envoyerPhoto("photo");
      final identite = await envoyerPhoto("identite");
      final permis = await envoyerPhoto("permis");
      final moto = await envoyerPhoto("moto");
      final carteGrise = await envoyerPhoto("carte_grise");

      await Supabase.instance.client.from("drivers").insert({
        "full_name": nomController.text.trim(),
        "phone": telephoneController.text.trim(),
        "profile_photo": photo,
        "id_document": identite,
        "driving_permit": permis,
        "vehicle_photo": moto,
        "vehicle_registration": carteGrise,
        "approval_status": "pending",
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

  Widget boutonDocument(String titre, String cle) {
    final fichier = fichiers[cle];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton.icon(
        onPressed: loading ? null : () => choisirPhoto(cle),
        icon: const Icon(Icons.photo_library),
        label: Text(fichier == null ? "Choisir : $titre" : fichier.name),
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
          boutonDocument("Photo de profil", "photo"),
          boutonDocument("Pièce d’identité", "identite"),
          boutonDocument("Permis de conduire", "permis"),
          boutonDocument("Photo de la moto", "moto"),
          boutonDocument("Carte grise", "carte_grise"),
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
