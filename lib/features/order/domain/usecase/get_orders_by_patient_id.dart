// domain/usecases/get_orders_by_patient_id.dart
import '../ entities/order_entity.dart';
import '../../../../core/error/failures.dart';

import 'package:dartz/dartz.dart';

import '../repository/order_repository.dart';

class GetOrdersByPatientId {
  final OrderRepository repository;

  GetOrdersByPatientId(this.repository);

  Future<Either<Failure, List<OrderEntity>>> call(String patientId) async {
    return await repository.getOrdersByPatientId(patientId);
  }
}