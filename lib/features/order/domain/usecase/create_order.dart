// domain/usecases/create_order.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class CreateOrder {
  final OrderRepository repository;

  CreateOrder(this.repository);

  Future<Either<Failure, OrderEntity>> call(OrderEntity order) async {
    return await repository.createOrder(order);
  }
}