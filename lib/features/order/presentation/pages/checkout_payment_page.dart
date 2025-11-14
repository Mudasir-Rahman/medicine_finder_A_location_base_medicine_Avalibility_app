import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' as fs;
import 'package:rx_locator/core/keys/app_secret.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'order_success_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CheckoutPaymentPage extends StatefulWidget {
  final String patientId;
  final double amount;
  final String currency;
  final String medicineId;
  final int quantity;
  final String pharmacyId;
  final String medicineName;
  final double unitPrice;
  final String? imageUrl;

  const CheckoutPaymentPage({
    super.key,
    required this.patientId,
    required this.amount,
    required this.currency,
    required this.medicineId,
    required this.quantity,
    required this.pharmacyId,
    required this.medicineName,
    required this.unitPrice,
    this.imageUrl,
  });

  @override
  State<CheckoutPaymentPage> createState() => _CheckoutPaymentPageState();
}

class _CheckoutPaymentPageState extends State<CheckoutPaymentPage> {
  bool _processing = false;
  String? _error;

  Future<void> _payWithStripe() async {
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      if (StripeKeys.publishableKey.isEmpty) {
        throw Exception('Stripe publishable key not set. Please add it in StripeKeys.publishableKey');
      }

      // Initialize Stripe publishable key (if not already in main.dart)
      if (fs.Stripe.publishableKey != StripeKeys.publishableKey) {
        fs.Stripe.publishableKey = StripeKeys.publishableKey;
      }

      String clientSecret = StripeKeys.examplePaymentIntentClientSecret;

      // Prefer fetching a fresh client secret from backend if configured
      if (StripeKeys.backendBaseUrl.isNotEmpty) {
        final uri = Uri.parse('${StripeKeys.backendBaseUrl}/create-payment-intent');
        final response = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'amount': (widget.amount * 100).round(), // minor units
            'currency': widget.currency,
            'metadata': {
              'patientId': widget.patientId,
              'medicineId': widget.medicineId,
              'quantity': widget.quantity,
            },
          }),
        );
        if (response.statusCode != 200) {
          throw Exception('Failed to create PaymentIntent: ${response.statusCode} ${response.body}');
        }
        final data = json.decode(response.body) as Map<String, dynamic>;
        clientSecret = data['clientSecret'] as String? ?? '';
      }

      if (clientSecret.isEmpty) {
        throw Exception('No PaymentIntent client secret. Configure StripeKeys.backendBaseUrl on server or set a test client secret.');
      }

      await fs.Stripe.instance.initPaymentSheet(
        paymentSheetParameters: fs.SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Rx Locator',
        ),
      );

      await fs.Stripe.instance.presentPaymentSheet();

      if (!mounted) return;
      await _createOrderAndGoSuccess();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _markPaidTest() {
    _createOrderAndGoSuccess();
  }

  Future<void> _createOrderAndGoSuccess() async {
    try {
      setState(() => _processing = true);
      final supa = Supabase.instance.client;
      final authUserId = supa.auth.currentUser?.id;
      final patientId = authUserId ?? widget.patientId;

      final medicineList = [
        {
          'id': widget.medicineId,
          'name': widget.medicineName,
          'qty': widget.quantity,
          'price': widget.unitPrice,
        }
      ];

      final payload = {
        'patient_id': patientId,
        'pharmacy_id': widget.pharmacyId,
        'medicine_list': medicineList,
        'total_price': widget.amount,
        'order_status': 'pending',
        'payment_status': 'paid',
        'payment_method': 'card',
        'prescription_image_url': null,
        'delivery_address': null,
        'notes': null,
      };

      await supa.from('orders').insert(payload);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OrderSuccessPage()),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Order Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Amount'),
                Text('\$${widget.amount.toStringAsFixed(2)} ${widget.currency.toUpperCase()}'),
              ],
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
            ],
            const Spacer(),
            if (StripeKeys.publishableKey.isEmpty || (StripeKeys.backendBaseUrl.isEmpty && StripeKeys.examplePaymentIntentClientSecret.isEmpty)) ...[
              const Text(
                'Stripe is not fully configured. Using test flow.\nSet StripeKeys.publishableKey and either configure StripeKeys.backendBaseUrl to fetch a PaymentIntent or set a test client secret.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _processing ? null : _markPaidTest,
                    child: Text(_processing ? 'Processing...' : 'Mark as Paid (Test)'),
                  ),
                ),
              ),
            ] else ...[
              SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _processing ? null : _payWithStripe,
                    child: Text(_processing ? 'Processing...' : 'Pay with Stripe'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
