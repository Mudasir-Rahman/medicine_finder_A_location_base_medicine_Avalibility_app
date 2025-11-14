// domain/usecases/watch_pharmacy_orders_stream.dart

import '../ entities/order_entity.dart';
import '../repository/order_repository.dart';

class WatchPharmacyOrdersStream {
  final OrderRepository repository;

  WatchPharmacyOrdersStream(this.repository);

  Stream<List<OrderEntity>> call(String pharmacyId) {
    return repository.watchPharmacyOrders(pharmacyId);
  }
}