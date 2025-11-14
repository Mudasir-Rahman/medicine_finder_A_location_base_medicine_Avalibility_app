// domain/usecases/check_order_exists.dart
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class CheckOrderExists {
  final OrderRepository repository;

  CheckOrderExists(this.repository);

  Future<Either<Failure, bool>> call(String orderId) async {
    return await repository.checkOrderExists(orderId);
  }
}