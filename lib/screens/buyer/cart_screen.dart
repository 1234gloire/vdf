import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/user_provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _checkout(BuildContext context, CartProvider cart) async {
    final userId = context.read<UserProvider>().user?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vous devez être connecté pour commander.')),
      );
      return;
    }
    final items = cart.items.values.toList();
    if (items.isEmpty) {
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final orderId = await context.read<OrderProvider>().createOrder(
            userId: userId,
            cartItems: items,
          );
      if (!context.mounted) {
        return;
      }
      cart.clear();
      messenger?.showSnackBar(
        SnackBar(content: Text('Commande $orderId enregistrée.')),
      );
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      messenger?.showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  String _formatPrice(double value) => '€${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panier'),
        actions: [
          IconButton(
            onPressed: () => context.read<CartProvider>().clear(),
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Vider le panier',
          ),
        ],
      ),
      body: Consumer<CartProvider>(
        builder: (context, cart, _) {
          if (cart.items.isEmpty) {
            return const Center(child: Text('Votre panier est vide.'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: cart.items.values.map((item) {
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        title: Text(item.product.title),
                        subtitle: Text(_formatPrice(item.product.price)),
                        leading: CircleAvatar(
                          child: Text(item.quantity.toString()),
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              onPressed: () => context
                                  .read<CartProvider>()
                                  .decreaseQuantity(item.product.id),
                              icon: const Icon(Icons.remove_circle_outline),
                              tooltip: 'Réduire la quantité',
                            ),
                            IconButton(
                              onPressed: () => context
                                  .read<CartProvider>()
                                  .addProduct(item.product),
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: 'Augmenter la quantité',
                            ),
                            IconButton(
                              onPressed: () => context
                                  .read<CartProvider>()
                                  .removeProduct(item.product.id),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Retirer',
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          _formatPrice(cart.totalAmount),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _checkout(context, cart),
                      child: const Text('Passer la commande'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
