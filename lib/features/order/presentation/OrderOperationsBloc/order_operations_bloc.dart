// presentation/blocs/order_operations_bloc/order_operations_bloc.dart
import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../domain/ entities/order_entity.dart';
import '../../domain/usecase/cancel_order.dart';
import '../../domain/usecase/create_order.dart';
import '../../domain/usecase/get_order_by_id.dart';
import '../../domain/usecase/watch_order_stream.dart';
import 'order_operations_event.dart';

part 'order_operations_state.dart';

class OrderOperationsBloc extends Bloc<OrderOperationsEvent, OrderOperationsState> {
  final CreateOrder createOrder;
  final CancelOrder cancelOrder;
  final GetOrderById getOrderById;
  final WatchOrderStream watchOrderStream;

  StreamSubscription? _orderSubscription;

  OrderOperationsBloc({
    required this.createOrder,
    required this.cancelOrder,
    required this.getOrderById,
    required this.watchOrderStream,
  }) : super(OrderOperationsInitial()) {
    on<CreateOrderEvent>(_onCreateOrder);
    on<CancelOrderEvent>(_onCancelOrder);
    on<LoadOrderDetail>(_onLoadOrderDetail);
    on<RefreshOrderDetail>(_onRefreshOrderDetail);
    on<ResetOrderOperations>(_onResetOrderOperations);
  }

  Future<void> _onCreateOrder(CreateOrderEvent event, Emitter<OrderOperationsState> emit) async {
    emit(OrderOperationsLoading());

    final result = await createOrder(event.order);

    result.fold(
          (failure) => emit(OrderOperationsError(failure.message)),
          (createdOrder) => emit(OrderCreated(createdOrder)),
    );
  }

  Future<void> _onCancelOrder(CancelOrderEvent event, Emitter<OrderOperationsState> emit) async {
    emit(OrderOperationsLoading());

    final result = await cancelOrder(event.orderId);

    result.fold(
          (failure) => emit(OrderOperationsError(failure.message)),
          (_) => emit(OrderCancelled(event.orderId)),
    );
  }

  Future<void> _onLoadOrderDetail(LoadOrderDetail event, Emitter<OrderOperationsState> emit) async {
    emit(OrderDetailLoading());

    _startOrderStream(event.orderId);

    final result = await getOrderById(event.orderId);

    result.fold(
          (failure) => emit(OrderOperationsError(failure.message)),
          (order) => emit(OrderDetailLoaded(order)),
    );
  }

  Future<void> _onRefreshOrderDetail(RefreshOrderDetail event, Emitter<OrderOperationsState> emit) async {
    if (state is OrderDetailLoaded) {
      final currentOrder = (state as OrderDetailLoaded).order;
      emit(OrderDetailLoaded(currentOrder));
    }

    final result = await getOrderById(event.orderId);

    result.fold(
          (failure) => emit(OrderOperationsError(failure.message)),
          (order) => emit(OrderDetailLoaded(order)),
    );
  }

  void _onResetOrderOperations(ResetOrderOperations event, Emitter<OrderOperationsState> emit) {
    _orderSubscription?.cancel();
    emit(OrderOperationsInitial());
  }

  void _startOrderStream(String orderId) {
    _orderSubscription?.cancel();
    _orderSubscription = watchOrderStream(orderId).listen(
          (order) => add(LoadOrderDetail(orderId)),
      onError: (error) {
        // Handle stream errors gracefully
        add(LoadOrderDetail(orderId));
      },
    );
  }

  @override
  Future<void> close() {
    _orderSubscription?.cancel();
    return super.close();
  }
}