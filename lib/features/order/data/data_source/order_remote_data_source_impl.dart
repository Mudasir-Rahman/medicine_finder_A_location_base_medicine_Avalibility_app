// data/datasources/remote/order_remote_data_source_impl.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/ entities/order_entity.dart';
import 'order_remote_data_source.dart';


class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  final SupabaseClient supabaseClient;

  OrderRemoteDataSourceImpl({required this.supabaseClient});

  @override
  Future<OrderEntity> createOrder(OrderEntity order) async {
    final orderMap = _orderToMap(order);

    final inserted = await supabaseClient
        .from('orders')
        .insert(orderMap)
        .select('*')
        .single();

    return _orderFromMap(inserted);
  }

  @override
  Future<OrderEntity> getOrderById(String orderId) async {
    final response = await supabaseClient
        .from('orders')
        .select('*')
        .eq('id', orderId)
        .single();

    return _orderFromMap(response);
  }

  @override
  Future<List<OrderEntity>> getOrdersByPatientId(String patientId) async {
    final response = await supabaseClient
        .from('orders')
        .select('*')
        .eq('patient_id', patientId)
        .order('created_at', ascending: false);

    return response.map(_orderFromMap).toList();
  }

  @override
  Future<List<OrderEntity>> getOrdersByPharmacyId(String pharmacyId) async {
    final response = await supabaseClient
        .from('orders')
        .select('*')
        .eq('pharmacy_id', pharmacyId)
        .order('created_at', ascending: false);

    return response.map(_orderFromMap).toList();
  }

  @override
  Future<List<OrderEntity>> getOrdersByStatus(OrderStatus status) async {
    final response = await supabaseClient
        .from('orders')
        .select('*')
        .eq('order_status', status.dbValue)
        .order('created_at', ascending: false);

    return response.map(_orderFromMap).toList();
  }

  @override
  Future<OrderEntity> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  }) async {
    final response = await supabaseClient
        .from('orders')
        .update({
      'order_status': newStatus.dbValue,
      'updated_at': DateTime.now().toIso8601String(),
    })
        .eq('id', orderId)
        .select('*')
        .single();

    return _orderFromMap(response);
  }

  @override
  Future<OrderEntity> updateOrder(OrderEntity order) async {
    final response = await supabaseClient
        .from('orders')
        .update(_orderToMap(order))
        .eq('id', order.id)
        .select('*')
        .single();

    return _orderFromMap(response);
  }

  @override
  Future<void> deleteOrder(String orderId) async {
    await supabaseClient
        .from('orders')
        .delete()
        .eq('id', orderId);
  }

  @override
  Stream<OrderEntity> watchOrder(String orderId) {
    return supabaseClient
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('id', orderId)
        .map((data) => _orderFromMap(data.first));
  }

  @override
  Stream<List<OrderEntity>> watchPatientOrders(String patientId) {
    return supabaseClient
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .map((data) => data.map(_orderFromMap).toList());
  }

  @override
  Stream<List<OrderEntity>> watchPharmacyOrders(String pharmacyId) {
    return supabaseClient
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('pharmacy_id', pharmacyId)
        .order('created_at', ascending: false)
        .map((data) => data.map(_orderFromMap).toList());
  }

  // Helper methods for conversion
  Map<String, dynamic> _orderToMap(OrderEntity order) {
    return {
      if (order.id.isNotEmpty) 'id': order.id,
      'patient_id': order.patientId,
      'pharmacy_id': order.pharmacyId,
      'medicine_list': order.items.map((e) => {
        'id': e.medicineId,
        'name': e.medicineName,
        'qty': e.quantity,
        'price': e.medicinePrice,
      }).toList(),
      'total_price': order.totalPrice,
      'order_status': order.orderStatus.dbValue,
      'payment_status': order.paymentMethod == PaymentMethod.card ? 'paid' : 'unpaid',
      'payment_method': order.paymentMethod.dbValue,
      'prescription_image_url': order.prescriptionImageUrl,
      'delivery_address': order.deliveryAddress,
      'notes': order.notes,
      'created_at': order.createdAt.toIso8601String(),
      'updated_at': order.updatedAt?.toIso8601String(),
    };
  }

  OrderEntity _orderFromMap(Map<String, dynamic> map) {
    final medicines = (map['medicine_list'] as List<dynamic>? ?? []);
    final items = medicines.map((m) {
      final mm = m as Map<String, dynamic>;
      return OrderItemEntity(
        medicineId: mm['id'].toString(),
        medicineName: (mm['name'] ?? '').toString(),
        medicineImageUrl: null,
        medicinePrice: (mm['price'] as num?)?.toDouble() ?? 0.0,
        quantity: (mm['qty'] as num?)?.toInt() ?? 1,
        subtotal: ((mm['price'] as num?)?.toDouble() ?? 0.0) * ((mm['qty'] as num?)?.toInt() ?? 1),
        dosage: '',
        manufacturer: '',
        genericName: '',
        description: '',
        category: '',
        requiresPrescription: false,
      );
    }).toList();

    return OrderEntity(
      id: map['id'].toString(),
      patientId: map['patient_id'].toString(),
      pharmacyId: map['pharmacy_id'].toString(),
      items: items,
      orderType: OrderType.delivery,
      orderStatus: OrderStatus.fromString(map['order_status'] ?? 'pending'),
      paymentMethod: PaymentMethod.fromString((map['payment_method'] ?? 'cash').toString()),
      orderDate: DateTime.tryParse(map['created_at'] ?? '') ?? DateTime.now(),
      totalPrice: (map['total_price'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse(map['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at']) : null,
      deliveryAddress: map['delivery_address'],
      prescriptionImageUrl: map['prescription_image_url'],
      notes: map['notes'],
      pharmacyName: null,
      patientName: null,
      patientPhone: null,
      patientAddress: null,
    );
  }

  // order_items table is not used in this schema; items are stored in medicine_list JSONB
}