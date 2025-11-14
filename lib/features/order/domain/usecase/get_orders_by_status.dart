// domain/usecases/get_orders_by_status.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class GetOrdersByStatus {
  final OrderRepository repository;

  GetOrdersByStatus(this.repository);

  Future<Either<Failure, List<OrderEntity>>> call(OrderStatus status) async {
    return await repository.getOrdersByStatus(status);
  }
}