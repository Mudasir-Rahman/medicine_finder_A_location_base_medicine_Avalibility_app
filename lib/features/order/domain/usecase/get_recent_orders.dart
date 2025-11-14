// domain/usecases/get_recent_orders.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class GetRecentOrders {
  final OrderRepository repository;

  GetRecentOrders(this.repository);

  Future<Either<Failure, List<OrderEntity>>> call({
    required String patientId,
    int limit = 10,
  }) async {
    return await repository.getRecentOrders(
      patientId: patientId,
      limit: limit,
    );
  }
}