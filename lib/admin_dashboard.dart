import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const adminGreen = Color(0xFF138A52);

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  bool loading = true;
  List<Map<String, dynamic>> chauffeurs = [];

  @override
  void initState() {
    super.initState();
    chargerChauffeurs();
  }

  Future<void> chargerChauffeurs() async {
    setState(() => loading = true);

    try {
      final resultat = await Supabase.instance.client
          .from('drivers')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        chauffeurs = List<Map<String, dynamic>>.from(resultat);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Future<void> ouvrirDocument(String? chemin, String titre) async {
    if (chemin == null || chemin.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Document absent : $titre")),
      );
      return;
    }
    try {
      final url = await Supabase.instance.client.storage
          .from("documents-chauffeurs")
          .createSignedUrl(chemin, 600);
      final ouvert = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ouvert && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d’ouvrir le document.")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur document : $e")),
      );
    }
  }

  Future<void> changerStatut(String id, String statut) async {
    try {
      await Supabase.instance.client
          .from('drivers')
          .update({'approval_status': statut})
          .eq('id', id);

      await chargerChauffeurs();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Statut du chauffeur mis à jour.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord administrateur'),
        backgroundColor: adminGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: chargerChauffeurs,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : chauffeurs.isEmpty
              ? const Center(
                  child: Text('Aucune demande de chauffeur pour le moment.'),
                )
              : ListView.builder(
                  itemCount: chauffeurs.length,
                  itemBuilder: (context, index) {
                    final chauffeur = chauffeurs[index];
                    final statut =
                        chauffeur['approval_status'] ?? 'pending';

                    return Card(
                      margin: const EdgeInsets.all(10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              chauffeur['full_name'] ?? 'Nom non renseigné',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('Téléphone : ${chauffeur['phone'] ?? ''}'),
                            Text('Statut : $statut'),
                            const SizedBox(height: 10),
                            const Text(
                              'Documents du chauffeur',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => ouvrirDocument(chauffeur['profile_photo'], 'Photo de profil'),
                                  icon: const Icon(Icons.person),
                                  label: const Text('Photo'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => ouvrirDocument(chauffeur['id_document'], 'Pièce d’identité'),
                                  icon: const Icon(Icons.badge),
                                  label: const Text('Identité'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => ouvrirDocument(chauffeur['driving_permit'], 'Permis de conduire'),
                                  icon: const Icon(Icons.credit_card),
                                  label: const Text('Permis'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => ouvrirDocument(chauffeur['vehicle_photo'], 'Photo de la moto'),
                                  icon: const Icon(Icons.motorcycle),
                                  label: const Text('Moto'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => ouvrirDocument(chauffeur['vehicle_registration'], 'Carte grise'),
                                  icon: const Icon(Icons.description),
                                  label: const Text('Carte grise'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (statut == 'pending')
                              Row(
                                children: [
                                  ElevatedButton(
                                    onPressed: () => changerStatut(
                                      chauffeur['id'].toString(),
                                      'approved',
                                    ),
                                    child: const Text('Valider'),
                                  ),
                                  const SizedBox(width: 10),
                                  ElevatedButton(
                                    onPressed: () => changerStatut(
                                      chauffeur['id'].toString(),
                                      'rejected',
                                    ),
                                    child: const Text('Refuser'),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
