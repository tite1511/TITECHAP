import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const dashboardGreen = Color(0xFF138A52);

class DriverDashboardPage extends StatefulWidget {
  const DriverDashboardPage({super.key});

  @override
  State<DriverDashboardPage> createState() => _DriverDashboardPageState();
}

class _DriverDashboardPageState extends State<DriverDashboardPage> {
  String driverName = 'Chauffeur TICHAP';
  int selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    loadDriver();
  }

  Future<void> loadDriver() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final driver = await Supabase.instance.client
        .from('drivers')
        .select('nom_complet')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (!mounted) return;

    if (driver != null) {
      setState(() {
        driverName = driver['nom_complet'] ?? 'Chauffeur TICHAP';
      });
    }
  }

  Future<void> logout() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<List<Map<String, dynamic>>> loadOrders() async {
    final result = await Supabase.instance.client
        .from('delivery_orders')
        .select('id, departure, destination, distance_km, price_fcfa, status')
        .eq('status', 'en attente')
        .filter('driver_id', 'is', null)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

  Widget ordersPage() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: loadOrders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Erreur : ${snapshot.error}'),
          );
        }

        final orders = snapshot.data ?? [];

        if (orders.isEmpty) {
          return const Center(
            child: Text('Aucune nouvelle commande pour le moment.'),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
            await loadOrders();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${order['departure']} → ${order['destination']}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text('Distance : ${order['distance_km']} km'),
                      Text('Prix : ${order['price_fcfa']} FCFA'),
                      const SizedBox(height: 12),
                      const Text(
                        'En attente',
                        style: TextStyle(
                          color: dashboardGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      ordersPage(),
      const Center(child: Text('Mes courses')),
      const Center(child: Text('Mes revenus')),
      const Center(child: Text('Mon profil')),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace chauffeur TICHAP'),
        backgroundColor: dashboardGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: dashboardGreen.withOpacity(0.1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Bienvenue,', style: TextStyle(fontSize: 16)),
                const SizedBox(height: 5),
                Text(
                  driverName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: pages[selectedIndex]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.notifications_active),
            label: 'Commandes',
          ),
          NavigationDestination(
            icon: Icon(Icons.motorcycle),
            label: 'Mes courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet),
            label: 'Revenus',
          ),
          NavigationDestination(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

