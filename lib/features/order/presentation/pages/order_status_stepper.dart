// presentation/shared/widgets/order_status_stepper.dart
import 'package:flutter/material.dart';

import '../../domain/ entities/order_entity.dart';


class OrderStatusStepper extends StatelessWidget {
  final OrderStatus currentStatus;
  final bool isDelivery;

  OrderStatusStepper({
    Key? key,
    required this.currentStatus,
    required this.isDelivery,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final steps = isDelivery ? _deliverySteps : _pickupSteps;
    final currentIndex = steps.indexWhere((step) => step.status == currentStatus);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (int i = 0; i < steps.length; i++)
            _buildStep(steps[i], i, currentIndex, i == steps.length - 1),
        ],
      ),
    );
  }

  Widget _buildStep(OrderStep step, int index, int currentIndex, bool isLast) {
    final isCompleted = index <= currentIndex;
    final isCurrent = index == currentIndex;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step Circle
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted ? Colors.green : Colors.grey[300],
            border: isCurrent ? Border.all(color: Colors.green, width: 3) : null,
          ),
          child: isCompleted
              ? const Icon(
            Icons.check,
            size: 18,
            color: Colors.white,
          )
              : null,
        ),
        const SizedBox(width: 16),

        // Step Content
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.title,
                style: TextStyle(
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isCompleted ? Colors.green : Colors.grey[700],
                  fontSize: 14,
                ),
              ),
              if (step.subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  step.subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
              if (!isLast) ...[
                const SizedBox(height: 12),
                Container(
                  height: 20,
                  width: 2,
                  color: isCompleted ? Colors.green : Colors.grey[300],
                  margin: const EdgeInsets.only(left: 15),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }

  final List<OrderStep> _deliverySteps = [
    OrderStep(OrderStatus.pending, 'Order Placed', 'We have received your order'),
    OrderStep(OrderStatus.confirmed, 'Order Confirmed', 'Pharmacy has confirmed your order'),
    OrderStep(OrderStatus.processing, 'Processing', 'Preparing your medicines'),
    OrderStep(OrderStatus.readyForPickup, 'Ready for Delivery', 'Package is ready'),
    OrderStep(OrderStatus.outForDelivery, 'Out for Delivery', 'On the way to you'),
    OrderStep(OrderStatus.delivered, 'Delivered', 'Package delivered successfully'),
  ];

  final List<OrderStep> _pickupSteps = [
    OrderStep(OrderStatus.pending, 'Order Placed', 'We have received your order'),
    OrderStep(OrderStatus.confirmed, 'Order Confirmed', 'Pharmacy has confirmed your order'),
    OrderStep(OrderStatus.processing, 'Processing', 'Preparing your medicines'),
    OrderStep(OrderStatus.readyForPickup, 'Ready for Pickup', 'Ready for collection'),
    OrderStep(OrderStatus.delivered, 'Picked Up', 'Order collected successfully'),
  ];
}

class OrderStep {
  final OrderStatus status;
  final String title;
  final String? subtitle;

  OrderStep(this.status, this.title, this.subtitle);
}