import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../providers/user_provider.dart';
import '../../routes/app_routes.dart';

class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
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
      context.read<ProductProvider>().listenToProducts(sellerId: sellerId);
    });
  }

  Future<void> _onRefresh() async {
    final sellerId = _sellerId ?? context.read<UserProvider>().user?.uid;
    if (sellerId != null) {
      await context.read<ProductProvider>().refresh(sellerId: sellerId);
    }
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le produit'),
        content: Text('Voulez-vous vraiment supprimer "${product.title}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) {
      return;
    }
    if (!mounted) {
      return;
    }
    final productProvider = context.read<ProductProvider>();
    final error = await productProvider.deleteProduct(product.id);
    if (!mounted) {
      return;
    }
    if (error != null) {
      messenger?.showSnackBar(SnackBar(content: Text(error)));
    } else {
      messenger?.showSnackBar(
        SnackBar(content: Text('${product.title} a été supprimé.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes produits'),
        actions: [
          IconButton(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.addProduct),
            icon: const Icon(Icons.add_box_outlined),
            tooltip: 'Ajouter un produit',
          ),
        ],
      ),
      body: Consumer2<UserProvider, ProductProvider>(
        builder: (context, userProvider, productProvider, _) {
          final user = userProvider.user;
          if (user == null) {
            return const Center(child: Text('Connectez-vous pour accéder à vos produits.'));
          }
          if (user.role != 'seller') {
            return const Center(child: Text('Accès réservé aux vendeurs.'));
          }

          final products = productProvider.allProducts;
          if (productProvider.isLoading && products.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if ((productProvider.errorMessage != null && products.isEmpty)) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(productProvider.errorMessage!),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _onRefresh,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          if (products.isEmpty) {
            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 200),
                  Center(child: Text('Vous n\'avez pas encore de produits.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.builder(
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text((index + 1).toString()),
                    ),
                    title: Text(product.title),
                    subtitle: Text(
                      '€${product.price.toStringAsFixed(2)} • '
                      '${product.isAvailable ? 'Disponible' : 'Indisponible'}',
                    ),
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.editProduct,
                            arguments: product.id,
                          ),
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Modifier',
                        ),
                        IconButton(
                          onPressed: () => _deleteProduct(product),
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Supprimer',
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
