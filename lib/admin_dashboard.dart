import 'dart:async';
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
  bool gpsLoading = false;
  List<Map<String, dynamic>> chauffeurs = [];
  List<Map<String, dynamic>> positions = [];
  Timer? gpsTimer;

  @override
  void initState() {
    super.initState();
    chargerChauffeurs();
    chargerPositions();
    gpsTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => chargerPositions(),
    );
  }

  Future<void> chargerChauffeurs() async {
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
        SnackBar(content: Text('Erreur chauffeurs : $e')),
      );
    }
  }

  Future<void> chargerPositions() async {
    if (gpsLoading) return;
    gpsLoading = true;

    try {
      final resultat = await Supabase.instance.client
          .from('driver_locations')
          .select()
          .order('updated_at', ascending: false);

      final locations =
          List<Map<String, dynamic>>.from(resultat);

      if (locations.isEmpty) {
        if (mounted) setState(() => positions = []);
        return;
      }

      final ids = locations
          .map((p) => p['driver_id'].toString())
          .toList();

      final resultatChauffeurs = await Supabase.instance.client
          .from('drivers')
          .select('id, full_name, phone')
          .inFilter('id', ids);

      final details =
          List<Map<String, dynamic>>.from(resultatChauffeurs);

      final parId = {
        for (final d in details) d['id'].toString(): d
      };

      final nouvellesPositions = locations.map((p) {
        final chauffeur = parId[p['driver_id'].toString()];
        return {
          ...p,
          'full_name': chauffeur?['full_name'] ?? 'Chauffeur',
          'phone': chauffeur?['phone'] ?? '',
        };
      }).toList();

      if (mounted) {
        setState(() => positions = nouvellesPositions);
      }
    } catch (e) {
      debugPrint('Erreur GPS administrateur : $e');
    } finally {
      gpsLoading = false;
    }
  }

  Future<void> ouvrirCarte(double latitude, double longitude) async {
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );
    await launchUrl(url, mode: LaunchMode.externalApplication);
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Widget sectionGPS() {
    return Card(
      margin: const EdgeInsets.all(10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, color: adminGreen),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Suivi GPS des chauffeurs',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: chargerPositions,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Text('${positions.length} chauffeur(s) avec position enregistrée'),
            const SizedBox(height: 10),
            if (positions.isEmpty)
              const Text('Aucune position GPS disponible.')
            else
              ...positions.map((p) {
                final lat = (p['latitude'] as num).toDouble();
                final lon = (p['longitude'] as num).toDouble();
                final date = DateTime.tryParse(
                  p['updated_at']?.toString() ?? '',
                );

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: adminGreen,
                    child: Icon(Icons.motorcycle, color: Colors.white),
                  ),
                  title: Text(
                    p['full_name'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Tél : ${p['phone']}\n'
                    'Position : ${lat.toStringAsFixed(5)}, '
                    '${lon.toStringAsFixed(5)}\n'
                    'Mise à jour : ${date?.toLocal().toString() ?? 'Inconnue'}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: 'Voir sur Google Maps',
                    icon: const Icon(Icons.map, color: adminGreen),
                    onPressed: () => ouvrirCarte(lat, lon),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget carteChauffeur(Map<String, dynamic> chauffeur) {
    final statut = chauffeur['approval_status'] ?? 'pending';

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
                  onPressed: () => ouvrirDocument(
                    chauffeur['profile_photo'], 'Photo de profil',
                  ),
                  icon: const Icon(Icons.person),
                  label: const Text('Photo'),
                ),
                OutlinedButton.icon(
                  onPressed: () => ouvrirDocument(
                    chauffeur['id_document'], 'Pièce d’identité',
                  ),
                  icon: const Icon(Icons.badge),
                  label: const Text('Identité'),
                ),
                OutlinedButton.icon(
                  onPressed: () => ouvrirDocument(
                    chauffeur['driving_permit'], 'Permis de conduire',
                  ),
                  icon: const Icon(Icons.credit_card),
                  label: const Text('Permis'),
                ),
                OutlinedButton.icon(
                  onPressed: () => ouvrirDocument(
                    chauffeur['vehicle_photo'], 'Photo de la moto',
                  ),
                  icon: const Icon(Icons.motorcycle),
                  label: const Text('Moto'),
                ),
                OutlinedButton.icon(
                  onPressed: () => ouvrirDocument(
                    chauffeur['vehicle_registration'], 'Carte grise',
                  ),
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
                      chauffeur['id'].toString(), 'approved',
                    ),
                    child: const Text('Valider'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () => changerStatut(
                      chauffeur['id'].toString(), 'rejected',
                    ),
                    child: const Text('Refuser'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    gpsTimer?.cancel();
    super.dispose();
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
            onPressed: () {
              chargerChauffeurs();
              chargerPositions();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                sectionGPS(),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Gestion des chauffeurs',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (chauffeurs.isEmpty)
                  const Center(
                    child: Text('Aucune demande de chauffeur pour le moment.'),
                  )
                else
                  ...chauffeurs.map(carteChauffeur),
              ],
            ),
    );
  }
}
