// presentation/blocs/order_list_bloc/order_list_state.dart


import 'package:equatable/equatable.dart';

import '../../domain/ entities/order_entity.dart';
import 'order_list_event.dart';

abstract class OrderListState extends Equatable {
  const OrderListState();
  @override
  List<Object> get props => [];
}

class OrderListInitial extends OrderListState {}
class OrderListLoading extends OrderListState {}
class OrderListLoaded extends OrderListState {
  final List<OrderEntity> orders;
  final List<OrderEntity> filteredOrders;
  final OrderStatus? currentFilter;
  final UserType userType;
  const OrderListLoaded({
    required this.orders,
    required this.filteredOrders,
    this.currentFilter,
    required this.userType,
  });
  @override
  List<Object> get props => [orders, filteredOrders, currentFilter ?? 'all', userType];
}
class OrderListError extends OrderListState {
  final String message;
  const OrderListError(this.message);
  @override
  List<Object> get props => [message];
}
class OrderStatusUpdating extends OrderListState {
  final List<OrderEntity> orders;
  final UserType userType;
  const OrderStatusUpdating(this.orders, this.userType);
  @override
  List<Object> get props => [orders, userType];
}
class OrderStatusUpdateSuccess extends OrderListState {
  final List<OrderEntity> orders;
  final String orderId;
  final OrderStatus newStatus;
  final UserType userType;
  const OrderStatusUpdateSuccess({
    required this.orders,
    required this.orderId,
    required this.newStatus,
    required this.userType,
  });
  @override
  List<Object> get props => [orders, orderId, newStatus, userType];
}
class OrderStatusUpdateError extends OrderListState {
  final List<OrderEntity> orders;
  final String message;
  final UserType userType;
  const OrderStatusUpdateError({
    required this.orders,
    required this.message,
    required this.userType,
  });
  @override
  List<Object> get props => [orders, message, userType];
}