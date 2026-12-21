import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const serviceGreen = Color(0xFF138A52);

class ServiceOrderPage extends StatefulWidget {
  final String title;
  final String serviceType;
  final String vehicleType;
  final int? ratePerKm;
  final bool quoteRequired;
  final bool passengerService;
  final bool goodsService;

  const ServiceOrderPage({
    super.key,
    required this.title,
    required this.serviceType,
    required this.vehicleType,
    this.ratePerKm,
    this.quoteRequired = false,
    this.passengerService = false,
    this.goodsService = false,
  });

  @override
  State<ServiceOrderPage> createState() => _ServiceOrderPageState();
}

class _ServiceOrderPageState extends State<ServiceOrderPage> {
  final departureController = TextEditingController();
  final destinationController = TextEditingController();
  final distanceController = TextEditingController();
  final goodsController = TextEditingController();
  final passengerController = TextEditingController(text: '2');

  String paymentMethod = 'Espèces à la livraison';
  int price = 0;
  bool loading = false;

  void calculatePrice() {
    final distance = double.tryParse(distanceController.text.replaceAll(',', '.')) ?? 0;
    if (widget.quoteRequired || widget.ratePerKm == null) {
      setState(() => price = 0);
      return;
    }
    final calculated = (distance * widget.ratePerKm!).ceil();
    setState(() => price = calculated < widget.ratePerKm! ? widget.ratePerKm! : calculated);
  }

  Future<void> submitOrder() async {
    final distance = double.tryParse(distanceController.text.replaceAll(',', '.')) ?? 0;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connectez-vous avant de commander.')),
      );
      return;
    }
    if (departureController.text.trim().isEmpty ||
        destinationController.text.trim().isEmpty || distance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Renseignez le départ, la destination et la distance.')),
      );
      return;
    }
    if (widget.goodsService && goodsController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Décrivez les marchandises à transporter.')),
      );
      return;
    }
    final passengers = int.tryParse(passengerController.text) ?? 0;
    if (widget.passengerService && passengers < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Indiquez au moins 2 passagers.')),
      );
      return;
    }

    setState(() => loading = true);
    try {
      await Supabase.instance.client.from('delivery_orders').insert({
        'client_auth_id': user.id,
        'client_name': user.userMetadata?['full_name'] ?? 'Client TICHAP',
        'client_phone': user.userMetadata?['phone'] ?? '',
        'departure': departureController.text.trim(),
        'destination': destinationController.text.trim(),
        'distance_km': distance,
        'price_fcfa': widget.quoteRequired ? 0 : price,
        'vehicle_type': widget.vehicleType,
        'service_type': widget.serviceType,
        'passenger_count': widget.passengerService ? passengers : null,
        'goods_description': widget.goodsService ? goodsController.text.trim() : null,
        'payment_method': paymentMethod,
        'payment_status': 'à régler',
        'status': 'en attente',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre demande a été enregistrée avec succès.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la commande : $e')),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    departureController.dispose();
    destinationController.dispose();
    distanceController.dispose();
    goodsController.dispose();
    passengerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: serviceGreen,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),
          TextField(
            controller: departureController,
            decoration: const InputDecoration(labelText: 'Lieu de départ', prefixIcon: Icon(Icons.location_on), border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: destinationController,
            decoration: const InputDecoration(labelText: 'Destination', prefixIcon: Icon(Icons.flag), border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: distanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => calculatePrice(),
            decoration: const InputDecoration(labelText: 'Distance routière en kilomètres', prefixIcon: Icon(Icons.route), border: OutlineInputBorder()),
          ),
          if (widget.passengerService) ...[
            const SizedBox(height: 14),
            TextField(
              controller: passengerController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Nombre de passagers (minimum 2)', prefixIcon: Icon(Icons.groups), border: OutlineInputBorder()),
            ),
          ],
          if (widget.goodsService) ...[
            const SizedBox(height: 14),
            TextField(
              controller: goodsController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description des marchandises', prefixIcon: Icon(Icons.inventory_2), border: OutlineInputBorder()),
            ),
          ],
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            value: paymentMethod,
            decoration: const InputDecoration(labelText: 'Mode de paiement', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'Espèces à la livraison', child: Text('Espèces à la livraison')),
              DropdownMenuItem(value: 'Orange Money', child: Text('Orange Money')),
              DropdownMenuItem(value: 'MTN Money', child: Text('MTN Money')),
              DropdownMenuItem(value: 'Moov Money', child: Text('Moov Money')),
              DropdownMenuItem(value: 'Wave', child: Text('Wave')),
            ],
            onChanged: (value) => setState(() => paymentMethod = value ?? paymentMethod),
          ),
          const SizedBox(height: 18),
          Card(
            color: const Color(0xFFE5F4EB),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: widget.quoteRequired
                  ? const Text('Tarif sur devis : notre équipe vous communiquera le prix après étude de votre demande.', style: TextStyle(fontWeight: FontWeight.w600))
                  : Column(
                      children: [
                        const Text('Prix estimé'),
                        const SizedBox(height: 6),
                        Text('$price FCFA', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: serviceGreen)),
                        Text('${widget.ratePerKm} FCFA/km, minimum ${widget.ratePerKm} FCFA'),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: loading ? null : submitOrder,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(loading ? 'Enregistrement...' : 'Confirmer ma demande'),
            style: FilledButton.styleFrom(backgroundColor: serviceGreen, padding: const EdgeInsets.all(16)),
          ),
          const SizedBox(height: 10),
          const Text('Remarque : le choix Mobile Money enregistre le mode souhaité. Le paiement en ligne réel nécessite une intégration avec chaque opérateur.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }
}
