// presentation/blocs/order_list_bloc/order_list_event.dart


import 'package:equatable/equatable.dart';

import '../../domain/ entities/order_entity.dart';

abstract class OrderListEvent extends Equatable {
  const OrderListEvent();
  @override
  List<Object> get props => [];
}

class LoadOrders extends OrderListEvent {
  final String userId;
  final UserType userType;
  const LoadOrders(this.userId, this.userType);
  @override
  List<Object> get props => [userId, userType];
}

class RefreshOrders extends OrderListEvent {
  final String userId;
  final UserType userType;
  const RefreshOrders(this.userId, this.userType);
  @override
  List<Object> get props => [userId, userType];
}

class OrdersUpdated extends OrderListEvent {
  final List<OrderEntity> orders;
  const OrdersUpdated(this.orders);
  @override
  List<Object> get props => [orders];
}

// FIXED: Renamed to avoid conflict with use case
class UpdateOrderStatusEvent extends OrderListEvent {
  final String orderId;
  final OrderStatus newStatus;
  const UpdateOrderStatusEvent(this.orderId, this.newStatus);
  @override
  List<Object> get props => [orderId, newStatus];
}

class FilterOrdersByStatus extends OrderListEvent {
  final OrderStatus? status;
  const FilterOrdersByStatus(this.status);
  @override
  List<Object> get props => [status ?? 'all'];
}

enum UserType { patient, pharmacy }