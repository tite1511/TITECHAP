import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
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

  StreamSubscription<Position>? _positionSubscription;
  bool _gpsStarting = false;

  Future<void> _syncGpsTracking(List<Map<String, dynamic>> courses) async {
    final active = courses.any((course) => course['status'] == 'en cours');

    if (active) {
      await _startDriverGps();
    } else {
      await _stopDriverGps();
    }
  }

  Future<void> _startDriverGps() async {
    if (driverId == null ||
        _positionSubscription != null ||
        _gpsStarting) return;

    _gpsStarting = true;

    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return;

      final id = driverId!;

      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((position) async {
        try {
          await Supabase.instance.client
              .from('driver_locations')
              .upsert({
            'driver_id': id,
            'latitude': position.latitude,
            'longitude': position.longitude,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }, onConflict: 'driver_id');
        } catch (e) {
          debugPrint('Erreur GPS chauffeur : $e');
        }
      });
    } catch (e) {
      debugPrint('Impossible de démarrer le GPS : $e');
    } finally {
      _gpsStarting = false;
    }
  }

  Future<void> _stopDriverGps() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
  }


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
        .select('id, full_name')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (!mounted) return;

    if (driver != null) {
      setState(() {
        driverId = driver['id'].toString();
        driverName = driver['full_name'] ?? 'Chauffeur TICHAP';
      });
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> logout() async {
    await _stopDriverGps();
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
  Future<List<Map<String, dynamic>>> loadMyCourses() async {
    if (driverId == null) return [];

    final result = await Supabase.instance.client
        .from('delivery_orders')
        .select('id, departure, destination, distance_km, price_fcfa, status, accepted_at, service_type, passenger_count, goods_description, payment_method')
        .eq('driver_id', driverId!)
        .order('accepted_at', ascending: false);

    final courses = List<Map<String, dynamic>>.from(result);
    await _syncGpsTracking(courses);
    return courses;
  }

Future<void> updateCourseStatus(String orderId, String currentStatus, String newStatus) async {
    try {
      await Supabase.instance.client.rpc('update_my_delivery_order_status', params: {
        'p_order_id': orderId,
        'p_new_status': newStatus,
      });
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Statut mis à jour : $newStatus')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  Future<void> acceptOrder(String orderId) async {
    try {
      await Supabase.instance.client.rpc('accept_delivery_order', params: {
        'p_order_id': orderId,
      });
      if (!mounted) return;
      setState(() => selectedIndex = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commande acceptée avec succès !')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  Future<List<Map<String, dynamic>>> loadOrders() async {
    final result = await Supabase.instance.client
        .from('delivery_orders')
        .select('id, departure, destination, distance_km, price_fcfa, status, service_type, passenger_count, goods_description, payment_method')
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
                    Text(course['price_fcfa'] == 0 ? 'Prix : sur devis' : 'Prix : ${course['price_fcfa']} FCFA'),
                    if (course['service_type'] != null) Text('Service : ${course['service_type']}'),
                    if (course['passenger_count'] != null) Text('Passagers : ${course['passenger_count']}'),
                    if (course['goods_description'] != null) Text('Marchandises : ${course['goods_description']}'),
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
                      Text(order['price_fcfa'] == 0 ? 'Prix : sur devis' : 'Prix : ${order['price_fcfa']} FCFA'),
                      if (order['service_type'] != null) Text('Service : ${order['service_type']}'),
                      if (order['passenger_count'] != null) Text('Passagers : ${order['passenger_count']}'),
                      if (order['goods_description'] != null) Text('Marchandises : ${order['goods_description']}'),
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
