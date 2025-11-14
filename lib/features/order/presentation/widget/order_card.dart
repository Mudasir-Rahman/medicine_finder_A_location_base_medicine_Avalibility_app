// presentation/shared/widgets/order_card.dart
import 'package:flutter/material.dart';

import '../../domain/ entities/order_entity.dart';


class OrderCard extends StatelessWidget {
  final OrderEntity order;
  final VoidCallback? onTap;
  final bool showPatientInfo;
  final bool showPharmacyInfo;
  final bool showStatusActions;

  const OrderCard({
    Key? key,
    required this.order,
    this.onTap,
    this.showPatientInfo = false,
    this.showPharmacyInfo = true,
    this.showStatusActions = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with Order ID and Status
              _buildHeader(),
              const SizedBox(height: 12),

              // Order Items
              _buildItemsList(),
              const SizedBox(height: 12),

              // Footer with total and additional info
              _buildFooter(),

              // Status Actions (for pharmacy)
              if (showStatusActions) ...[
                const SizedBox(height: 12),
                _buildStatusActions(context),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order #${order.id.substring(0, 8)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatDate(order.orderDate),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        _buildStatusChip(order.orderStatus),
      ],
    );
  }

  Widget _buildItemsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Items (${order.items.length})',
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        ...order.items.take(2).map((item) => _buildItemRow(item)),
        if (order.items.length > 2)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '+ ${order.items.length - 2} more items',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildItemRow(OrderItemEntity item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.medicineName,
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '× ${item.quantity}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '\$${item.subtotal.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FIXED: Handle nullable pharmacyName
            if (showPharmacyInfo && (order.pharmacyName?.isNotEmpty ?? false))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  order.pharmacyName ?? 'Unknown Pharmacy', // Provide fallback
                  style: const TextStyle(fontSize: 12),
                ),
              ),

            // FIXED: Handle nullable patientName
            if (showPatientInfo && (order.patientName?.isNotEmpty ?? false))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  order.patientName ?? 'Unknown Patient', // Provide fallback
                  style: const TextStyle(fontSize: 12),
                ),
              ),

            Text(
              'Total: \$${order.totalPrice.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
        Chip(
          label: Text(order.isDelivery ? 'Delivery' : 'Pickup'),
          backgroundColor: order.isDelivery ? Colors.blue[50] : Colors.green[50],
          labelStyle: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildStatusActions(BuildContext context) {
    return Row(
      children: [
        if (order.orderStatus == OrderStatus.pending)
          _buildActionButton(
            context,
            'Confirm',
            Colors.green,
            OrderStatus.confirmed,
          ),
        if (order.orderStatus == OrderStatus.confirmed)
          _buildActionButton(
            context,
            'Process',
            Colors.blue,
            OrderStatus.processing,
          ),
        if (order.orderStatus == OrderStatus.processing)
          _buildActionButton(
            context,
            order.isDelivery ? 'Ready for Delivery' : 'Ready for Pickup',
            Colors.orange,
            OrderStatus.readyForPickup,
          ),
        if (order.orderStatus == OrderStatus.readyForPickup && order.isDelivery)
          _buildActionButton(
            context,
            'Out for Delivery',
            Colors.purple,
            OrderStatus.outForDelivery,
          ),
        if ((order.orderStatus == OrderStatus.readyForPickup && !order.isDelivery) ||
            order.orderStatus == OrderStatus.outForDelivery)
          _buildActionButton(
            context,
            'Complete',
            Colors.green,
            OrderStatus.delivered,
          ),
      ],
    );
  }

  Widget _buildActionButton(BuildContext context, String text, Color color, OrderStatus newStatus) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ElevatedButton(
          onPressed: () => _onStatusUpdate(context, newStatus),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8),
          ),
          child: Text(
            text,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
  }

  void _onStatusUpdate(BuildContext context, OrderStatus newStatus) {
    // This will be handled by the parent widget
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Order Status'),
        content: Text('Change order status to ${newStatus.displayName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Parent will handle the actual update
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(OrderStatus status) {
    final statusConfig = _getStatusConfig(status);
    return Chip(
      label: Text(
        status.displayName,
        style: TextStyle(
          fontSize: 12,
          color: statusConfig.textColor,
          fontWeight: FontWeight.w500,
        ),
      ),
      backgroundColor: statusConfig.backgroundColor,
      side: BorderSide.none,
    );
  }

  StatusConfig _getStatusConfig(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return StatusConfig(Colors.orange[100]!, Colors.orange[800]!);
      case OrderStatus.confirmed:
        return StatusConfig(Colors.blue[100]!, Colors.blue[800]!);
      case OrderStatus.processing:
        return StatusConfig(Colors.purple[100]!, Colors.purple[800]!);
      case OrderStatus.readyForPickup:
        return StatusConfig(Colors.green[100]!, Colors.green[800]!);
      case OrderStatus.outForDelivery:
        return StatusConfig(Colors.teal[100]!, Colors.teal[800]!);
      case OrderStatus.delivered:
        return StatusConfig(Colors.green[100]!, Colors.green[800]!);
      case OrderStatus.cancelled:
        return StatusConfig(Colors.red[100]!, Colors.red[800]!);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class StatusConfig {
  final Color backgroundColor;
  final Color textColor;

  StatusConfig(this.backgroundColor, this.textColor);
}