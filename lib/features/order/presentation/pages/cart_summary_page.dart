import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rx_locator/features/medicine/presentation/bloc/medicine_bloc.dart';
import 'package:rx_locator/features/medicine/presentation/bloc/medicine_event.dart';
import 'package:rx_locator/features/medicine/presentation/bloc/medicine_state.dart';
import 'checkout_payment_page.dart';

class CartSummaryPage extends StatefulWidget {
  final String medicineId;
  final String patientId;

  const CartSummaryPage({super.key, required this.medicineId, required this.patientId});

  @override
  State<CartSummaryPage> createState() => _CartSummaryPageState();
}

class _CartSummaryPageState extends State<CartSummaryPage> {
  int _qty = 1;

  @override
  void initState() {
    super.initState();
    context.read<MedicineBloc>().add(GetMedicineDetailEvent(widget.medicineId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cart Summary')),
      body: BlocBuilder<MedicineBloc, MedicineState>(
        builder: (context, state) {
          if (state is MedicineLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is MedicineError) {
            return Center(child: Text(state.message));
          }
          if (state is MedicineDetailLoaded) {
            final m = state.medicine;
            final price = m.price ?? 0.0;
            final total = price * _qty;
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: (m.imageUrl != null && m.imageUrl!.isNotEmpty)
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(m.imageUrl!, fit: BoxFit.cover),
                              )
                            : Icon(Icons.medication, color: Colors.grey[500]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.medicineName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(m.genericName, style: TextStyle(color: Colors.grey[600])),
                            const SizedBox(height: 8),
                            Text('Unit Price: \$${price.toStringAsFixed(2)}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w600)),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: _qty > 1
                                ? () => setState(() => _qty -= 1)
                                : null,
                          ),
                          Text('$_qty', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () => setState(() => _qty += 1),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('\$${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Spacer(),
                  SafeArea(
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CheckoutPaymentPage(
                                patientId: widget.patientId,
                                amount: total,
                                currency: 'usd',
                                medicineId: widget.medicineId,
                                quantity: _qty,
                                pharmacyId: m.pharmacyId,
                                medicineName: m.medicineName,
                                unitPrice: price,
                                imageUrl: m.imageUrl,
                              ),
                            ),
                          );
                        },
                        child: const Text('Continue to Payment'),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
