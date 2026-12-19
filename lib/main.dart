import 'package:flutter/material.dart';

void main() {
  runApp(const TichapApp());
}
import 'package:flutter/material.dart';

void main() {
  runApp(const TichapApp());
}

class TichapApp extends StatelessWidget {
  const TichapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TICHAP',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF138A52),
        ),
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
        backgroundColor: const Color(0xFF138A52),
        foregroundColor: Colors.white,
        title: const Text(
          'TICHAP',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bienvenue sur TICHAP',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Que souhaitez-vous faire aujourd’hui ?',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 25),
            serviceCard(
              icon: Icons.motorcycle,
              title: 'Transport en moto',
              description: 'Déplacez-vous rapidement.',
            ),
            serviceCard(
              icon: Icons.inventory_2,
              title: 'Livraison de colis',
              description: 'Envoyez vos colis en toute simplicité.',
            ),
            serviceCard(
              icon: Icons.local_shipping,
              title: 'Tricycle et camionnette',
              description: 'Transportez vos marchandises.',
            ),
            const SizedBox(height: 25),
            const Text(
              'Zone de service',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nidrou, Piandrou et villages environnants',
              style: TextStyle(fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  Widget serviceCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: Icon(
          icon,
          color: const Color(0xFF138A52),
          size: 38,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(description),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {},
      ),
    );
  }
}

