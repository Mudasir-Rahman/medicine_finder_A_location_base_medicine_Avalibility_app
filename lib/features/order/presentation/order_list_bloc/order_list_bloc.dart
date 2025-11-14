// presentation/blocs/order_list_bloc/order_list_bloc.dart
import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../domain/ entities/order_entity.dart';
import '../../domain/usecase/get_orders_by_patient_id.dart';
import '../../domain/usecase/get_orders_by_pharmacy_id.dart';
import '../../domain/usecase/update_order_status.dart';
import '../../domain/usecase/watch_patient_orders_stream.dart';
import '../../domain/usecase/watch_pharmacy_orders_stream.dart';
import 'order_list_event.dart';
import 'order_list_state.dart';



class OrderListBloc extends Bloc<OrderListEvent, OrderListState> {
  final GetOrdersByPatientId getOrdersByPatientId;
  final GetOrdersByPharmacyId getOrdersByPharmacyId;
  final WatchPatientOrdersStream watchPatientOrdersStream;
  final WatchPharmacyOrdersStream watchPharmacyOrdersStream;
  final UpdateOrderStatus updateOrderStatus; // This is the use case

  StreamSubscription? _ordersSubscription;
  OrderStatus? _currentFilter;
  UserType? _currentUserType;

  OrderListBloc({
    required this.getOrdersByPatientId,
    required this.getOrdersByPharmacyId,
    required this.watchPatientOrdersStream,
    required this.watchPharmacyOrdersStream,
    required this.updateOrderStatus, // Use case
  }) : super(OrderListInitial()) {
    on<LoadOrders>(_onLoadOrders);
    on<RefreshOrders>(_onRefreshOrders);
    on<OrdersUpdated>(_onOrdersUpdated);
    on<UpdateOrderStatusEvent>(_onUpdateOrderStatus); // FIXED: Use the event name
    on<FilterOrdersByStatus>(_onFilterOrdersByStatus);
  }

  Future<void> _onLoadOrders(LoadOrders event, Emitter<OrderListState> emit) async {
    emit(OrderListLoading());
    _currentUserType = event.userType;
    _startOrdersStream(event.userId, event.userType);

    final result = await _getOrders(event.userId, event.userType);
    result.fold(
          (failure) => emit(OrderListError(failure.message)),
          (orders) => emit(OrderListLoaded(
        orders: orders,
        filteredOrders: _applyFilter(orders, _currentFilter),
        currentFilter: _currentFilter,
        userType: event.userType,
      )),
    );
  }

  Future<void> _onRefreshOrders(RefreshOrders event, Emitter<OrderListState> emit) async {
    if (state is OrderListLoaded) {
      final currentState = state as OrderListLoaded;
      emit(OrderListLoaded(
        orders: currentState.orders,
        filteredOrders: currentState.filteredOrders,
        currentFilter: currentState.currentFilter,
        userType: currentState.userType,
      ));
    }

    final result = await _getOrders(event.userId, event.userType);
    result.fold(
          (failure) => emit(OrderListError(failure.message)),
          (orders) => emit(OrderListLoaded(
        orders: orders,
        filteredOrders: _applyFilter(orders, _currentFilter),
        currentFilter: _currentFilter,
        userType: event.userType,
      )),
    );
  }

  void _onOrdersUpdated(OrdersUpdated event, Emitter<OrderListState> emit) {
    if (state is OrderListLoaded) {
      final currentState = state as OrderListLoaded;
      emit(OrderListLoaded(
        orders: event.orders,
        filteredOrders: _applyFilter(event.orders, _currentFilter),
        currentFilter: _currentFilter,
        userType: currentState.userType,
      ));
    }
  }

  // FIXED: This now uses UpdateOrderStatusEvent (the event)
  Future<void> _onUpdateOrderStatus(UpdateOrderStatusEvent event, Emitter<OrderListState> emit) async {
    if (state is OrderListLoaded) {
      final currentState = state as OrderListLoaded;
      emit(OrderStatusUpdating(currentState.orders, currentState.userType));

      // FIXED: This uses updateOrderStatus (the use case)
      final result = await updateOrderStatus(
        orderId: event.orderId,
        newStatus: event.newStatus,
      );

      result.fold(
            (failure) => emit(OrderStatusUpdateError(
          orders: currentState.orders,
          message: failure.message,
          userType: currentState.userType,
        )),
            (updatedOrder) => emit(OrderStatusUpdateSuccess(
          orders: currentState.orders,
          orderId: event.orderId,
          newStatus: event.newStatus,
          userType: currentState.userType,
        )),
      );
    }
  }

  void _onFilterOrdersByStatus(FilterOrdersByStatus event, Emitter<OrderListState> emit) {
    if (state is OrderListLoaded) {
      final currentState = state as OrderListLoaded;
      _currentFilter = event.status;

      emit(OrderListLoaded(
        orders: currentState.orders,
        filteredOrders: _applyFilter(currentState.orders, event.status),
        currentFilter: event.status,
        userType: currentState.userType,
      ));
    }
  }

  Future<Either<Failure, List<OrderEntity>>> _getOrders(String userId, UserType userType) {
    return userType == UserType.patient
        ? getOrdersByPatientId(userId)
        : getOrdersByPharmacyId(userId);
  }

  void _startOrdersStream(String userId, UserType userType) {
    _ordersSubscription?.cancel();

    final stream = userType == UserType.patient
        ? watchPatientOrdersStream(userId)
        : watchPharmacyOrdersStream(userId);

    _ordersSubscription = stream.listen(
          (orders) => add(OrdersUpdated(orders)),
      onError: (error) => add(OrdersUpdated([])),
    );
  }

  List<OrderEntity> _applyFilter(List<OrderEntity> orders, OrderStatus? filter) {
    if (filter == null) return orders;
    return orders.where((order) => order.orderStatus == filter).toList();
  }

  @override
  Future<void> close() {
    _ordersSubscription?.cancel();
    return super.close();
  }
}