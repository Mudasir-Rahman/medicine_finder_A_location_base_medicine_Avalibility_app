// domain/repositories/order_repository.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

abstract class OrderRepository {
  // CREATE
  Future<Either<Failure, OrderEntity>> createOrder(OrderEntity order);

  // READ
  Future<Either<Failure, OrderEntity>> getOrderById(String orderId);
  Future<Either<Failure, List<OrderEntity>>> getOrdersByPatientId(String patientId);
  Future<Either<Failure, List<OrderEntity>>> getOrdersByPharmacyId(String pharmacyId);
  Future<Either<Failure, List<OrderEntity>>> getOrdersByStatus(OrderStatus status);

  // UPDATE
  Future<Either<Failure, OrderEntity>> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  });

  Future<Either<Failure, OrderEntity>> updateOrder(OrderEntity order);

  // DELETE
  Future<Either<Failure, void>> cancelOrder(String orderId);
  Future<Either<Failure, void>> deleteOrder(String orderId);

  // SPECIAL QUERIES
  Future<Either<Failure, List<OrderEntity>>> getRecentOrders({
    required String patientId,
    int limit = 10,
  });

  Future<Either<Failure, bool>> checkOrderExists(String orderId);

  // REAL-TIME UPDATES (streams don't use Either)
  Stream<OrderEntity> watchOrder(String orderId);
  Stream<List<OrderEntity>> watchPatientOrders(String patientId);
  Stream<List<OrderEntity>> watchPharmacyOrders(String pharmacyId);
}