// domain/usecases/get_order_by_id.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class GetOrderById {
  final OrderRepository repository;

  GetOrderById(this.repository);

  Future<Either<Failure, OrderEntity>> call(String orderId) async {
    return await repository.getOrderById(orderId);
  }
}