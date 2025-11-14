// domain/usecases/update_order_status.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class UpdateOrderStatus {
  final OrderRepository repository;

  UpdateOrderStatus(this.repository);

  Future<Either<Failure, OrderEntity>> call({
    required String orderId,
    required OrderStatus newStatus,
  }) async {
    return await repository.updateOrderStatus(
      orderId: orderId,
      newStatus: newStatus,
    );
  }
}