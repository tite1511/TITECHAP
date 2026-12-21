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
  String? driverId;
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
        .select('id, nom_complet')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (!mounted) return;

    if (driver != null) {
      setState(() {
        driverId = driver['id'].toString();
        driverName = driver['nom_complet'] ?? 'Chauffeur TICHAP';
      });
    }
  }

  Future<void> logout() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
  Future<List<Map<String, dynamic>>> loadMyCourses() async {
    if (driverId == null) return [];

    final result = await Supabase.instance.client
        .from('delivery_orders')
        .select('id, departure, destination, distance_km, price_fcfa, status, accepted_at')
        .eq('driver_id', driverId!)
        .order('accepted_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

Future<void> updateCourseStatus(String orderId, String currentStatus, String newStatus) async {
  if (driverId == null) return;
  try {
    final result = await Supabase.instance.client
        .from('delivery_orders')
        .update({'status': newStatus})
        .eq('driver_id', driverId!)
        .eq('id', orderId)
        .eq('status', currentStatus)
        .select()
        .maybeSingle();
    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La course a changé de statut. Actualisez.')),
      );
    } else {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Statut mis à jour : ' + newStatus)),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur : ' + e.toString())),
    );
  }
}

Future<void> acceptOrder(String orderId) async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;

  if (user == null) return;

  try {
    final driver = await client
        .from('drivers')
        .select('id')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (driver == null) {
      throw Exception('Profil chauffeur introuvable.');
    }

    final result = await client
        .from('delivery_orders')
        .update({
          'driver_id': driver['id'],
          'status': 'acceptée',
          'accepted_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', orderId)
        .eq('status', 'en attente')
        .filter('driver_id', 'is', null)
        .select()
        .maybeSingle();

    if (!mounted) return;

    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cette commande a déjà été prise.'),
        ),
      );
    } else {
      setState(() {
        selectedIndex = 1;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Commande acceptée avec succès !'),
        ),
      );
    }
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur : $e')),
    );
  }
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

  Widget myCoursesPage() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: loadMyCourses(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Erreur : ${snapshot.error}'));
        }

        final courses = snapshot.data ?? [];

        if (courses.isEmpty) {
          return const Center(child: Text('Aucune course acceptée.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: courses.length,
          itemBuilder: (context, index) {
            final course = courses[index];

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${course['departure']} → ${course['destination']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('Distance : ${course['distance_km']} km'),
                    Text('Prix : ${course['price_fcfa']} FCFA'),
                    const SizedBox(height: 8),
                    Text('Statut : ${course['status']}'),
                    const SizedBox(height: 10),
                    if (course['status'] == 'acceptée')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => updateCourseStatus(
                            course['id'].toString(),
                            'acceptée',
                            'en cours',
                          ),
                          child: const Text('Démarrer la course'),
                        ),
                      ),
                    if (course['status'] == 'en cours')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => updateCourseStatus(
                            course['id'].toString(),
                            'en cours',
                            'terminée',
                          ),
                          child: const Text('Terminer la course'),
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
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => acceptOrder(order['id']),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: dashboardGreen,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Accepter la commande'),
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
      myCoursesPage(),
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
