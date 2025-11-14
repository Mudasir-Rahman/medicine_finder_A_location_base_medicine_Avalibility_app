// domain/usecases/watch_order_stream.dart


import '../ entities/order_entity.dart';
import '../repository/order_repository.dart';

class WatchOrderStream {
  final OrderRepository repository;

  WatchOrderStream(this.repository);

  Stream<OrderEntity> call(String orderId) {
    return repository.watchOrder(orderId);
  }
}