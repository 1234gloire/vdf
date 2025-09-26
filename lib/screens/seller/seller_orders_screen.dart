import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/user_provider.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  String? _sellerId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sellerId = context.read<UserProvider>().user?.uid;
      if (sellerId == null) {
        return;
      }
      setState(() => _sellerId = sellerId);
      context.read<OrderProvider>().listenToSellerOrders(sellerId);
    });
  }

  Future<void> _onRefresh() async {
    final sellerId = _sellerId ?? context.read<UserProvider>().user?.uid;
    if (sellerId != null) {
      await context.read<OrderProvider>().listenToSellerOrders(sellerId);
    }
  }

  Future<void> _updateStatus(OrderModel order, OrderStatus status) async {
    if (order.status == status) {
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await context.read<OrderProvider>().updateStatus(order.id, status);
      messenger?.showSnackBar(
        SnackBar(content: Text('Commande ${order.id} mise à jour.')),
      );
    } catch (error) {
      messenger?.showSnackBar(
        SnackBar(content: Text('Échec de la mise à jour: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusItems = OrderStatus.values
        .map(
          (status) => DropdownMenuItem<OrderStatus>(
            value: status,
            child: Text(_statusLabel(status)),
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Commandes vendeur'),
        actions: [
          IconButton(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Consumer2<UserProvider, OrderProvider>(
        builder: (context, userProvider, orderProvider, _) {
          final user = userProvider.user;
          if (user == null) {
            return const Center(child: Text('Connectez-vous pour voir vos commandes.'));
          }
          if (user.role != 'seller') {
            return const Center(child: Text('Accès réservé aux vendeurs.'));
          }

          final orders = orderProvider.orders;
          if (orderProvider.isLoading && orders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (orderProvider.errorMessage != null && orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(orderProvider.errorMessage!),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _onRefresh,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          if (orders.isEmpty) {
            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 200),
                  Center(child: Text('Aucune commande pour le moment.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ExpansionTile(
                    title: Text('Commande ${order.id}'),
                    subtitle: Text(
                      'Statut : ${_statusLabel(order.status)} • Total : €${order.totalAmount.toStringAsFixed(2)}',
                    ),
                    trailing: DropdownButton<OrderStatus>(
                      value: order.status,
                      items: statusItems,
                      onChanged: (status) {
                        if (status != null) {
                          _updateStatus(order, status);
                        }
                      },
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Client : ${order.userId}'),
                            const SizedBox(height: 8),
                            ...order.items.map(
                              (item) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(item.product.title),
                                subtitle: Text('Quantité : ${item.quantity}'),
                                trailing: Text('€${item.lineTotal.toStringAsFixed(2)}'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _statusLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'En attente';
      case OrderStatus.confirmed:
        return 'Confirmée';
      case OrderStatus.shipped:
        return 'Expédiée';
      case OrderStatus.delivered:
        return 'Livrée';
      case OrderStatus.cancelled:
        return 'Annulée';
    }
  }
}
