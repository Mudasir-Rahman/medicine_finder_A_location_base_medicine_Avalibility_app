// presentation/shared/pages/order_list_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/ entities/order_entity.dart';
import '../order_list_bloc/order_list_bloc.dart';
import '../order_list_bloc/order_list_event.dart';
import '../order_list_bloc/order_list_state.dart';
import '../widget/order_card.dart';
import 'order_detail_page.dart';
import 'package:rx_locator/init_dependence.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';


class OrderListPage extends StatefulWidget {
  final String userId;
  final UserType userType;
  final String pageTitle;

  const OrderListPage({
    Key? key,
    required this.userId,
    required this.userType,
    required this.pageTitle,
  }) : super(key: key);

  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  StreamSubscription<List<Map<String, dynamic>>>? _ordersSub;
  final Set<String> _notifiedOrderIds = {};

  @override
  void initState() {
    super.initState();
    // Start bloc
    // Bloc is provided in build via BlocProvider
    // Start realtime listener for completed orders (patient side only)
    if (widget.userType == UserType.patient) {
      final supa = Supabase.instance.client;
      _ordersSub = supa
          .from('orders')
          .stream(primaryKey: ['id'])
          .eq('patient_id', widget.userId)
          .listen((rows) {
        for (final row in rows) {
          final id = row['id']?.toString() ?? '';
          final status = (row['order_status'] ?? '').toString().toLowerCase();
          if (status == 'completed' && !_notifiedOrderIds.contains(id) && mounted) {
            _notifiedOrderIds.add(id);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Your order has been completed!'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OrderListBloc(
        getOrdersByPatientId: sl(),
        getOrdersByPharmacyId: sl(),
        watchPatientOrdersStream: sl(),
        watchPharmacyOrdersStream: sl(),
        updateOrderStatus: sl(),
      )..add(LoadOrders(widget.userId, widget.userType)),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.pageTitle),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 1,
          actions: [
            _buildFilterButton(context),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => context.read<OrderListBloc>().add(RefreshOrders(widget.userId, widget.userType)),
            ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    return BlocBuilder<OrderListBloc, OrderListState>(
      builder: (context, state) {
        if (state is OrderListLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is OrderListError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  state.message,
                  style: TextStyle(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.read<OrderListBloc>().add(LoadOrders(widget.userId, widget.userType)),
                  child: const Text('Try Again'),
                ),
              ],
            ),
          );
        }

        if (state is OrderListLoaded) {
          final orders = state.filteredOrders;

          if (orders.isEmpty) {
            return _buildEmptyState(state.currentFilter);
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<OrderListBloc>().add(RefreshOrders(widget.userId, widget.userType));
            },
            child: ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                return OrderCard(
                  order: order,
                  onTap: () => _navigateToOrderDetail(context, order),
                  showPatientInfo: widget.userType == UserType.pharmacy,
                  showPharmacyInfo: widget.userType == UserType.patient,
                  showStatusActions: widget.userType == UserType.pharmacy,
                );
              },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildEmptyState(OrderStatus? filter) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            filter == null ? 'No orders yet' : 'No ${filter.displayName.toLowerCase()} orders',
            style: const TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            filter == null
                ? 'Your orders will appear here'
                : 'No orders with ${filter.displayName.toLowerCase()} status',
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(BuildContext context) {
    return PopupMenuButton<OrderStatus?>(
      icon: const Icon(Icons.filter_list),
      onSelected: (status) {
        context.read<OrderListBloc>().add(FilterOrdersByStatus(status));
      },
      itemBuilder: (context) => [
        const PopupMenuItem<OrderStatus?>(
          value: null,
          child: Text('All Orders'),
        ),
        ...OrderStatus.values.map((status) => PopupMenuItem<OrderStatus?>(
          value: status,
          child: Text(status.displayName),
        )).toList(),
      ],
    );
  }

  void _navigateToOrderDetail(BuildContext context, OrderEntity order) {
    // Navigate to order detail page
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(orderId: order.id),
      ),
    );
  }
}