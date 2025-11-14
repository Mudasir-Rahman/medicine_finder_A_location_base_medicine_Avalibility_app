// presentation/shared/pages/order_detail_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/ entities/order_entity.dart';
import '../OrderOperationsBloc/order_operations_bloc.dart';
import '../OrderOperationsBloc/order_operations_event.dart';
import '../widget/order_card.dart';
import 'order_status_stepper.dart';


class OrderDetailPage extends StatelessWidget {
  final String orderId;

  const OrderDetailPage({Key? key, required this.orderId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OrderOperationsBloc(
        createOrder: context.read(),
        cancelOrder: context.read(),
        getOrderById: context.read(),
        watchOrderStream: context.read(),
      )..add(LoadOrderDetail(orderId)),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Order Details'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 1,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => context.read<OrderOperationsBloc>().add(RefreshOrderDetail(orderId)),
            ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    return BlocBuilder<OrderOperationsBloc, OrderOperationsState>(
      builder: (context, state) {
        if (state is OrderDetailLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is OrderOperationsError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  state.message,
                  style: TextStyle(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<OrderOperationsBloc>().add(LoadOrderDetail(orderId)),
                  child: const Text('Try Again'),
                ),
              ],
            ),
          );
        }

        if (state is OrderDetailLoaded) {
          final order = state.order;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order Status Stepper
                OrderStatusStepper(
                  currentStatus: order.orderStatus,
                  isDelivery: order.isDelivery,
                ),
                const SizedBox(height: 24),

                // Order Details Card
                OrderCard(
                  order: order,
                  showPatientInfo: true,
                  showPharmacyInfo: true,
                  showStatusActions: false,
                ),
                const SizedBox(height: 24),

                // Order Items Details
                _buildOrderItems(order),
                const SizedBox(height: 24),

                // Order Information
                _buildOrderInformation(order),
                const SizedBox(height: 24),

                // Action Buttons
                _buildActionButtons(context, order),
              ],
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildOrderItems(OrderEntity order) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Items',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...order.items.map((item) => _buildOrderItem(item)),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '\$${order.totalPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderItem(OrderItemEntity item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          // Medicine Image
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
            ),
            child: item.medicineImageUrl != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                item.medicineImageUrl!,
                fit: BoxFit.cover,
              ),
            )
                : Icon(Icons.medication, color: Colors.grey[400]),
          ),
          const SizedBox(width: 12),

          // Medicine Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.medicineName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.dosage} • ${item.manufacturer}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  'Generic: ${item.genericName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

          // Price and Quantity
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${item.medicinePrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '× ${item.quantity}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                '\$${item.subtotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderInformation(OrderEntity order) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('Order ID', order.id),
            _buildInfoRow('Order Date', _formatDate(order.orderDate)),
            _buildInfoRow('Order Type', order.isDelivery ? 'Delivery' : 'Pickup'),
            _buildInfoRow('Payment Method', order.paymentMethod.displayName),

            // FIXED: Handle nullable deliveryAddress
            if (order.deliveryAddress != null)
              _buildInfoRow('Delivery Address', order.deliveryAddress!),

            // FIXED: Handle nullable pharmacyName
            if (order.pharmacyName != null && order.pharmacyName!.isNotEmpty)
              _buildInfoRow('Pharmacy', order.pharmacyName!),

            // FIXED: Handle nullable patientName
            if (order.patientName != null && order.patientName!.isNotEmpty)
              _buildInfoRow('Patient', order.patientName!),

            // FIXED: Handle nullable notes
            if (order.notes != null && order.notes!.isNotEmpty)
              _buildInfoRow('Notes', order.notes!),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, OrderEntity order) {
    return Row(
      children: [
        if (order.canBeCancelled)
          Expanded(
            child: ElevatedButton(
              onPressed: () => _cancelOrder(context, order.id),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Cancel Order'),
            ),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to Orders'),
          ),
        ),
      ],
    );
  }

  void _cancelOrder(BuildContext context, String orderId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Order'),
        content: const Text('Are you sure you want to cancel this order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<OrderOperationsBloc>().add(CancelOrderEvent(orderId));
            },
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}