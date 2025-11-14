// domain/usecases/get_orders_by_pharmacy_id.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class GetOrdersByPharmacyId {
  final OrderRepository repository;

  GetOrdersByPharmacyId(this.repository);

  Future<Either<Failure, List<OrderEntity>>> call(String pharmacyId) async {
    return await repository.getOrdersByPharmacyId(pharmacyId);
  }
}