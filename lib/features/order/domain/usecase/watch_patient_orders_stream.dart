// domain/usecases/watch_patient_orders_stream.dart


import '../ entities/order_entity.dart';
import '../repository/order_repository.dart';

class WatchPatientOrdersStream {
  final OrderRepository repository;

  WatchPatientOrdersStream(this.repository);

  Stream<List<OrderEntity>> call(String patientId) {
    return repository.watchPatientOrders(patientId);
  }
}