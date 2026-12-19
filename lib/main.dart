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
      home: Scaffold(
        appBar: AppBar(
          title: const Text('TICHAP'),
          backgroundColor: const Color(0xFF138A52),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text(
            'Bienvenue sur TICHAP',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

