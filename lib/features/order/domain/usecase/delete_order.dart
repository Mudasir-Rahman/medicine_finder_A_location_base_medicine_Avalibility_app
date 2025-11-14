// domain/usecases/delete_order.dart
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class DeleteOrder {
  final OrderRepository repository;

  DeleteOrder(this.repository);

  Future<Either<Failure, void>> call(String orderId) async {
    return await repository.deleteOrder(orderId);
  }
}