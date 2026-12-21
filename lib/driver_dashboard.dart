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


  @override
  Widget build(BuildContext context) {
    final pages = [
      const Center(child: Text('Nouvelles commandes')),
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
                const Text(
                  'Bienvenue,',
                  style: TextStyle(fontSize: 16),
                ),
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


