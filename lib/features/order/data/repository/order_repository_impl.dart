// data/repositories/order_repository_impl.dart
import '../../../../core/error/failures.dart';

import '../../domain/ entities/order_entity.dart';
import '../../domain/repository/order_repository.dart';
import '../data_source/order_remote_data_source.dart';
import 'package:dartz/dartz.dart';

class OrderRepositoryImpl implements OrderRepository {
  final OrderRemoteDataSource remoteDataSource;

  OrderRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, OrderEntity>> createOrder(OrderEntity order) async {
    try {
      _validateOrder(order);
      final createdOrder = await remoteDataSource.createOrder(order);
      return Right(createdOrder);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(OrderCreationFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, OrderEntity>> getOrderById(String orderId) async {
    try {
      final order = await remoteDataSource.getOrderById(orderId);
      return Right(order);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(OrderNotFoundFailure(orderId));
    }
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getOrdersByPatientId(String patientId) async {
    try {
      final orders = await remoteDataSource.getOrdersByPatientId(patientId);
      return Right(orders);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(DatabaseFailure('Failed to fetch patient orders: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getOrdersByPharmacyId(String pharmacyId) async {
    try {
      final orders = await remoteDataSource.getOrdersByPharmacyId(pharmacyId);
      return Right(orders);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(DatabaseFailure('Failed to fetch pharmacy orders: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getOrdersByStatus(OrderStatus status) async {
    try {
      final orders = await remoteDataSource.getOrdersByStatus(status);
      return Right(orders);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(DatabaseFailure('Failed to fetch orders by status: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, OrderEntity>> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  }) async {
    try {
      final updatedOrder = await remoteDataSource.updateOrderStatus(
        orderId: orderId,
        newStatus: newStatus,
      );
      return Right(updatedOrder);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(OrderStatusUpdateFailure(newStatus.displayName));
    }
  }

  @override
  Future<Either<Failure, OrderEntity>> updateOrder(OrderEntity order) async {
    try {
      final updatedOrder = await remoteDataSource.updateOrder(order);
      return Right(updatedOrder);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(OrderUpdateFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> cancelOrder(String orderId) async {
    try {
      final orderResult = await getOrderById(orderId);

      return orderResult.fold(
            (failure) => Left(failure),
            (order) async {
          if (!order.canBeCancelled) {
            return Left(OrderCancellationFailure(order.orderStatus.displayName));
          }

          final updateResult = await updateOrderStatus(
            orderId: orderId,
            newStatus: OrderStatus.cancelled,
          );

          return updateResult.fold(
                (failure) => Left(failure),
                (_) => const Right(null),
          );
        },
      );
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(OrderProcessingFailure('Failed to cancel order: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteOrder(String orderId) async {
    try {
      await remoteDataSource.deleteOrder(orderId);
      return const Right(null);
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(OrderDeletionFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getRecentOrders({
    required String patientId,
    int limit = 10,
  }) async {
    try {
      final ordersResult = await getOrdersByPatientId(patientId);

      return ordersResult.fold(
            (failure) => Left(failure),
            (orders) {
          orders.sort((a, b) => b.orderDate.compareTo(a.orderDate));
          return Right(orders.take(limit).toList());
        },
      );
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(DatabaseFailure('Failed to fetch recent orders: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, bool>> checkOrderExists(String orderId) async {
    try {
      final orderResult = await getOrderById(orderId);
      return orderResult.fold(
            (failure) {
          if (failure is OrderNotFoundFailure) {
            return const Right(false);
          }
          return Left(failure);
        },
            (_) => const Right(true),
      );
    } on Failure catch (failure) {
      return Left(failure);
    } catch (e) {
      return Left(DatabaseFailure('Failed to check order existence: ${e.toString()}'));
    }
  }

  // Stream methods remain the same (they don't use Either)
  @override
  Stream<OrderEntity> watchOrder(String orderId) {
    return remoteDataSource.watchOrder(orderId);
  }

  @override
  Stream<List<OrderEntity>> watchPatientOrders(String patientId) {
    return remoteDataSource.watchPatientOrders(patientId);
  }

  @override
  Stream<List<OrderEntity>> watchPharmacyOrders(String pharmacyId) {
    return remoteDataSource.watchPharmacyOrders(pharmacyId);
  }

  // Private validation method
  void _validateOrder(OrderEntity order) {
    if (order.items.isEmpty) {
      throw const EmptyOrderFailure();
    }

    if (order.totalPrice <= 0) {
      throw const InvalidOrderPriceFailure();
    }

    if (order.hasPrescriptionItems && order.prescriptionImageUrl == null) {
      throw const PrescriptionRequiredFailure();
    }

    if (order.isDelivery && order.deliveryAddress == null) {
      throw const DeliveryAddressRequiredFailure();
    }
  }
}