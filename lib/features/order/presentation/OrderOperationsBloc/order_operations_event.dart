// presentation/blocs/order_operations_bloc/order_operations_event.dart

import 'package:equatable/equatable.dart';

import '../../domain/ entities/order_entity.dart';

abstract class OrderOperationsEvent extends Equatable {
  const OrderOperationsEvent();
  @override
  List<Object> get props => [];
}

class CreateOrderEvent extends OrderOperationsEvent {
  final OrderEntity order;
  const CreateOrderEvent(this.order);
  @override
  List<Object> get props => [order];
}

class CancelOrderEvent extends OrderOperationsEvent {
  final String orderId;
  const CancelOrderEvent(this.orderId);
  @override
  List<Object> get props => [orderId];
}

class LoadOrderDetail extends OrderOperationsEvent {
  final String orderId;
  const LoadOrderDetail(this.orderId);
  @override
  List<Object> get props => [orderId];
}

class RefreshOrderDetail extends OrderOperationsEvent {
  final String orderId;
  const RefreshOrderDetail(this.orderId);
  @override
  List<Object> get props => [orderId];
}

class ResetOrderOperations extends OrderOperationsEvent {}