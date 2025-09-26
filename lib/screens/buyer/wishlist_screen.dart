import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../routes/app_routes.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  bool _isRefreshing = false;

  Future<void> _refreshProducts(
    ProductProvider productProvider,
    List<String> productIds,
  ) async {
    if (_isRefreshing) {
      return;
    }
    setState(() => _isRefreshing = true);
    await Future.wait(
      productIds.map((id) => productProvider.fetchProduct(id)),
    );
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _toggleWishlist(String productId) async {
    final wishlist = context.read<WishlistProvider>();
    final error = await wishlist.toggle(productId);
    if (!mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    } else {
      final isFavourite = wishlist.isInWishlist(productId);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isFavourite
                ? 'Produit ajouté à la wishlist.'
                : 'Produit retiré de la wishlist.',
          ),
        ),
      );
    }
  }

  void _addToCart(ProductModel product) {
    if (!product.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce produit n\'est plus disponible.')),
      );
      return;
    }
    context.read<CartProvider>().addProduct(product);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(content: Text('${product.title} a été ajouté au panier.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ma wishlist')),
      body: Consumer2<WishlistProvider, ProductProvider>(
        builder: (context, wishlist, productProvider, _) {
          if (wishlist.isAnonymous) {
            return const Center(child: Text('Connectez-vous pour enregistrer vos favoris.'));
          }

          final productIds = wishlist.productIds;
          if (productIds.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => _refreshProducts(productProvider, productIds),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 200),
                  Center(child: Text('Votre wishlist est vide.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => _refreshProducts(productProvider, productIds),
            child: ListView.builder(
              itemCount: productIds.length,
              itemBuilder: (context, index) {
                final productId = productIds[index];
                final product = productProvider.findById(productId);
                if (product == null) {
                  return FutureBuilder<ProductModel?>(
                    future: productProvider.fetchProduct(productId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const ListTile(
                          leading: CircularProgressIndicator(),
                          title: Text('Chargement du produit...'),
                        );
                      }
                      final fetchedProduct = snapshot.data;
                      if (fetchedProduct == null) {
                        return ListTile(
                          title: Text('Produit $productId introuvable.'),
                          trailing: IconButton(
                            onPressed: () => _toggleWishlist(productId),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        );
                      }
                      return _WishlistProductTile(
                        product: fetchedProduct,
                        onAddToCart: () => _addToCart(fetchedProduct),
                        onRemove: () => _toggleWishlist(productId),
                        showAvailability: true,
                      );
                    },
                  );
                }
                return _WishlistProductTile(
                  product: product,
                  onAddToCart: () => _addToCart(product),
                  onRemove: () => _toggleWishlist(product.id),
                  showAvailability: true,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _WishlistProductTile extends StatelessWidget {
  const _WishlistProductTile({
    required this.product,
    required this.onAddToCart,
    required this.onRemove,
    this.showAvailability = false,
  });

  final ProductModel product;
  final VoidCallback onAddToCart;
  final VoidCallback onRemove;
  final bool showAvailability;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: product.primaryImage.isNotEmpty
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  product.primaryImage,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.image_outlined),
                ),
              )
            : const Icon(Icons.image_outlined),
        onTap: () => Navigator.of(context).pushNamed(
          AppRoutes.productDetail,
          arguments: product.id,
        ),
        title: Text(product.title),
        subtitle: Text(
          '€${product.price.toStringAsFixed(2)}'
          '${showAvailability ? (product.isAvailable ? ' • Disponible' : ' • Indisponible') : ''}',
        ),
        trailing: Wrap(
          spacing: 8,
          children: [
            IconButton(
              onPressed: onAddToCart,
              icon: const Icon(Icons.add_shopping_cart_outlined),
              tooltip: 'Ajouter au panier',
            ),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Retirer de la wishlist',
            ),
          ],
        ),
      ),
    );
  }
}
