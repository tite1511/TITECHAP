import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_page.dart';
import 'client_access_page.dart';

import 'driver_access_page.dart';
import 'driver_reset_password_page.dart';
import 'service_order_page.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  runApp(const TichapApp());
}

const green = Color(0xFF138A52);

class TichapApp extends StatefulWidget {
  const TichapApp({super.key});

  @override
  State<TichapApp> createState() => _TichapAppState();
}

class _TichapAppState extends State<TichapApp> {
  final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  StreamSubscription<AuthState>? authSubscription;

  @override
  void initState() {
    super.initState();

    authSubscription =
        Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => const DriverResetPasswordPage(),
            ),
          );
        }
      },
      onError: (error, stackTrace) {},
    );
  }

  @override
  void dispose() {
    authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'TICHAP',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      appBar: AppBar(
        backgroundColor: green,
        foregroundColor: Colors.white,
        title: const Text('TICHAP'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Bienvenue sur TICHAP',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Que souhaitez-vous faire aujourd’hui ?'),
          const SizedBox(height: 25),
          serviceCard(
            context,
            Icons.motorcycle,
            'Transport en moto',
            'Déplacez-vous rapidement.',
            const ClientAccessPage(),
          ),
          serviceCard(
            context,
            Icons.inventory_2,
            'Livraison de colis',
            'Envoyez vos colis en toute simplicité.',
            const ClientAccessPage(destination: ServiceOrderPage(title: 'Livraison de colis', serviceType: 'colis', vehicleType: 'moto', ratePerKm: 500)),
          ),
          serviceCard(
            context,
            Icons.local_shipping,
            'Tricycle et camionnette',
            'Transportez vos marchandises.',
            const ClientAccessPage(destination: TricycleChoicePage()),
          ),
          serviceCard(
            context,
            Icons.airport_shuttle,
            'Camionnette - marchandises',
            'Transport de marchandises sur devis.',
            const ClientAccessPage(destination: ServiceOrderPage(title: 'Camionnette - marchandises', serviceType: 'camionnette_marchandises', vehicleType: 'camionnette', quoteRequired: true, goodsService: true)),
          ),
          serviceCard(
            context,
            Icons.motorcycle,
            'Espace chauffeur',
            'Inscrivez-vous pour devenir chauffeur TICHAP.',
            const DriverAccessPage(),
          ),
          serviceCard(
            context,
            Icons.admin_panel_settings,
            'Espace administrateur',
            'Gérer les chauffeurs et les commandes.',
            const AdminLoginPage(),
          ),
          const SizedBox(height: 25),
          const Text(
            'Zone de service',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Nidrou, Piandrou et villages environnants'),
        ],
      ),
    );
  }

  Widget serviceCard(
    BuildContext context,
    IconData icon,
    String title,
    String description,
    Widget page,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: Icon(icon, color: green, size: 38),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          );
        },
      ),
    );
  }
}

class TricycleChoicePage extends StatelessWidget {
  const TricycleChoicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Services tricycle'), backgroundColor: green, foregroundColor: Colors.white),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Choisissez le service tricycle', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 18),
        Card(child: ListTile(leading: const Icon(Icons.groups, color: green, size: 36), title: const Text('Transport collectif de passagers'), subtitle: const Text('Pour plusieurs personnes qui voyagent ensemble.'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServiceOrderPage(title: 'Tricycle - transport collectif', serviceType: 'tricycle_passagers', vehicleType: 'tricycle', quoteRequired: true, passengerService: true))))),
        Card(child: ListTile(leading: const Icon(Icons.inventory_2, color: green, size: 36), title: const Text('Transport de marchandises'), subtitle: const Text('Pour les colis et marchandises volumineux.'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServiceOrderPage(title: 'Tricycle - marchandises', serviceType: 'tricycle_marchandises', vehicleType: 'tricycle', quoteRequired: true, goodsService: true))))),
      ]),
    );
  }
}

class MotoPage extends StatefulWidget {
  const MotoPage({super.key});

  @override
  State<MotoPage> createState() => _MotoPageState();
}

class _MotoPageState extends State<MotoPage> {
  final departController = TextEditingController();
  final destinationController = TextEditingController();
  final distanceController = TextEditingController();

  int prix = 400;
  String paymentMethod = 'Espèces à la livraison';

  void calculerPrix() {
    final distance = double.tryParse(distanceController.text) ?? 0;
    setState(() {
      prix = distance <= 0 ? 400 : (distance * 250).ceil();
      if (prix < 400) prix = 400;
    });
  }

  @override
  void dispose() {
    departController.dispose();
    destinationController.dispose();
    distanceController.dispose();
    super.dispose();
  }


  Future<void> confirmerCommande() async {
    final distance = double.tryParse(distanceController.text) ?? 0;

    if (departController.text.trim().isEmpty ||
        destinationController.text.trim().isEmpty ||
        distance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir tous les champs correctement.'),
        ),
      );
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez vous connecter avant de commander.')),
      );
      return;
    }

    try {
      final gpsActive = await Geolocator.isLocationServiceEnabled();
      if (!gpsActive) {
        throw Exception('Active le GPS de ton téléphone pour commander.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Autorisation GPS nécessaire pour commander.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      await Supabase.instance.client.from('delivery_orders').insert({
        'client_auth_id': user.id,
        'client_latitude': position.latitude,
        'client_longitude': position.longitude,
        'client_name': user.userMetadata?['full_name'] ?? 'Client TICHAP',
        'client_phone': user.userMetadata?['phone'] ?? '',
        'departure': departController.text.trim(),
        'destination': destinationController.text.trim(),
        'distance_km': distance,
        'price_fcfa': prix,
        'vehicle_type': 'moto',
        'service_type': 'transport_moto',
        'payment_method': paymentMethod,
        'payment_status': 'à régler',
        'status': 'en attente',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Commande enregistrée avec succès !'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l’enregistrement : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transport en moto'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Commander une moto',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: departController,
            decoration: const InputDecoration(
              labelText: 'Lieu de départ',
              prefixIcon: Icon(Icons.location_on),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: destinationController,
            decoration: const InputDecoration(
              labelText: 'Destination',
              prefixIcon: Icon(Icons.flag),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: distanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => calculerPrix(),
            decoration: const InputDecoration(
              labelText: 'Distance routière en kilomètres',
              prefixIcon: Icon(Icons.route),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            value: paymentMethod,
            decoration: const InputDecoration(
              labelText: 'Mode de paiement',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'Espèces à la livraison', child: Text('Espèces à la livraison')),
              DropdownMenuItem(value: 'Orange Money', child: Text('Orange Money')),
              DropdownMenuItem(value: 'MTN Money', child: Text('MTN Money')),
              DropdownMenuItem(value: 'Moov Money', child: Text('Moov Money')),
              DropdownMenuItem(value: 'Wave', child: Text('Wave')),
            ],
            onChanged: (value) => setState(() => paymentMethod = value ?? paymentMethod),
          ),
          const SizedBox(height: 25),
          Card(
            color: const Color(0xFFE5F4EB),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('Prix estimé'),
                  const SizedBox(height: 8),
                  Text(
                    '$prix FCFA',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: green,
                    ),
                  ),
                  const Text('250 FCFA/km - minimum 400 FCFA'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: green,
              padding: const EdgeInsets.all(16),
            ),
            onPressed: confirmerCommande,
            child: const Text('Confirmer ma commande'),
          ),
        ],
      ),
    );
  }
}

class ComingSoonPage extends StatelessWidget {
  final String title;

  const ComingSoonPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(
        child: Text('Ce service sera bientôt disponible.'),
      ),
    );
  }
}


