// presentation/blocs/order_operations_bloc/order_operations_state.dart
part of 'order_operations_bloc.dart';

abstract class OrderOperationsState extends Equatable {
  const OrderOperationsState();
  @override
  List<Object> get props => [];
}

class OrderOperationsInitial extends OrderOperationsState {}

class OrderOperationsLoading extends OrderOperationsState {}

class OrderDetailLoading extends OrderOperationsState {}

class OrderDetailLoaded extends OrderOperationsState {
  final OrderEntity order;
  const OrderDetailLoaded(this.order);
  @override
  List<Object> get props => [order];
}

class OrderCreated extends OrderOperationsState {
  final OrderEntity order;
  const OrderCreated(this.order);
  @override
  List<Object> get props => [order];
}

class OrderCancelled extends OrderOperationsState {
  final String orderId;
  const OrderCancelled(this.orderId);
  @override
  List<Object> get props => [orderId];
}

class OrderOperationsError extends OrderOperationsState {
  final String message;
  const OrderOperationsError(this.message);
  @override
  List<Object> get props => [message];
}