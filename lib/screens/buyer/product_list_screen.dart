import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/product/product_card.dart';

enum ProductListType {
  all('Tous les produits'),
  category('Catégorie'),
  seller('Vendeur'),
  wishlist('Favoris'),
  search('Recherche');

  const ProductListType(this.displayName);
  final String displayName;
}

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({
    super.key,
    required this.title,
    this.type = ProductListType.all,
    this.categoryFilter,
    this.sellerFilter,
    this.showFilters = true,
    this.showSort = true,
    this.emptyMessage,
    this.emptyIcon,
  });

  final String title;
  final ProductListType type;
  final String? categoryFilter;
  final String? sellerFilter;
  final bool showFilters;
  final bool showSort;
  final String? emptyMessage;
  final IconData? emptyIcon;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  bool _isGridView = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  void _initializeData() {
    final productProvider = context.read<ProductProvider>();
    switch (widget.type) {
      case ProductListType.category:
        if (widget.categoryFilter != null) {
          productProvider.updateCategory(widget.categoryFilter!);
        }
        productProvider.listenToProducts();
        break;
      case ProductListType.seller:
        if (widget.sellerFilter != null) {
          productProvider.listenToProducts(sellerId: widget.sellerFilter!);
        }
        break;
      default:
        productProvider.listenToProducts();
    }
  }

  Future<void> _onRefresh() {
    switch (widget.type) {
      case ProductListType.seller:
        return context
            .read<ProductProvider>()
            .refresh(sellerId: widget.sellerFilter);
      default:
        return context.read<ProductProvider>().refresh();
    }
  }

  void _addToCart(ProductModel product) {
    if (!product.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce produit n\'est plus disponible')),
      );
      return;
    }
    context.read<CartProvider>().addProduct(product);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.title} ajouté au panier')),
    );
  }

  Future<void> _toggleWishlist(ProductModel product) async {
    final wishlist = context.read<WishlistProvider>();
    final error = await wishlist.toggle(product.id);
    if (!mounted) {
      return;
    }
    final isFavourite = wishlist.isInWishlist(product.id);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error ??
              (isFavourite
                  ? '${product.title} ajouté aux favoris'
                  : '${product.title} retiré des favoris'),
        ),
        backgroundColor: error == null ? null : Colors.red,
      ),
    );
  }

  void _showSortOptions() {
    final currentSort = context.read<ProductProvider>().filters.sortBy;
    showModalBottomSheet<ProductSortBy>(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Trier par',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ...ProductSortBy.values.map(
            (sortBy) => RadioMenuButton<ProductSortBy>(
              value: sortBy,
              groupValue: currentSort,
              onChanged: (value) {
                if (value != null) {
                  context.read<ProductProvider>().updateSortBy(value);
                  Navigator.pop(context);
                }
              },
              child: Text(sortBy.label),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<ProductModel> _filteredProducts(
    ProductProvider provider,
    WishlistProvider wishlist,
  ) {
    switch (widget.type) {
      case ProductListType.wishlist:
        return provider.products
            .where((product) => wishlist.isInWishlist(product.id))
            .toList();
      default:
        return provider.products;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            onPressed: () => setState(() => _isGridView = !_isGridView),
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            tooltip: _isGridView ? 'Vue liste' : 'Vue grille',
          ),
          if (widget.showSort)
            IconButton(
              onPressed: _showSortOptions,
              icon: const Icon(Icons.sort),
              tooltip: 'Trier',
            ),
          IconButton(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Consumer3<ProductProvider, CartProvider, WishlistProvider>(
        builder: (context, products, cart, wishlist, _) {
          if (products.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (products.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(products.errorMessage!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _onRefresh,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }

          final filteredProducts = _filteredProducts(products, wishlist);
          if (filteredProducts.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: Column(
              children: [
                if (widget.type != ProductListType.wishlist)
                  _buildInfoBar(filteredProducts.length),
                Expanded(
                  child: _isGridView
                      ? _buildGrid(filteredProducts, wishlist)
                      : _buildList(filteredProducts, wishlist),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoBar(int count) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context)
          .colorScheme
          .surfaceContainerHighest
          .withAlpha((0.3 * 255).round()),
      child: Text(
        '$count produit${count > 1 ? 's' : ''}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }

  Widget _buildEmptyState() {
    final message = widget.emptyMessage ?? _defaultEmptyMessage();
    final icon = widget.emptyIcon ?? _defaultEmptyIcon();
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          if (widget.type == ProductListType.wishlist) ...[
            const SizedBox(height: 8),
            const Text(
              'Les produits que vous ajouterez aux favoris apparaîtront ici',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Découvrir des produits'),
            ),
          ],
        ],
      ),
    );
  }

  String _defaultEmptyMessage() {
    switch (widget.type) {
      case ProductListType.wishlist:
        return 'Votre liste de favoris est vide';
      case ProductListType.category:
        return 'Aucun produit dans cette catégorie';
      case ProductListType.seller:
        return 'Ce vendeur n\'a pas encore de produits';
      case ProductListType.search:
        return 'Aucun résultat trouvé';
      default:
        return 'Aucun produit disponible';
    }
  }

  IconData _defaultEmptyIcon() {
    switch (widget.type) {
      case ProductListType.wishlist:
        return Icons.favorite_outline;
      case ProductListType.category:
        return Icons.category_outlined;
      case ProductListType.seller:
        return Icons.store_outlined;
      case ProductListType.search:
        return Icons.search_off;
      default:
        return Icons.inventory_outlined;
    }
  }

  Widget _buildList(List<ProductModel> products, WishlistProvider wishlist) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final isInWishlist = wishlist.isInWishlist(product.id);
        return FriperyProductCard(
          product: product,
          isInWishlist: isInWishlist,
          compact: false,
          onFavoriteToggle: () => _toggleWishlist(product),
          onAddToCart: () => _addToCart(product),
          onTap: () {
            Navigator.of(context).pushNamed(
              AppRoutes.productDetail,
              arguments: product.id,
            );
          },
        );
      },
    );
  }

  Widget _buildGrid(List<ProductModel> products, WishlistProvider wishlist) {
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final isInWishlist = wishlist.isInWishlist(product.id);
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.of(context).pushNamed(
                AppRoutes.productDetail,
                arguments: product.id,
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: product.primaryImage.isNotEmpty
                      ? Image.network(
                          product.primaryImage,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey[200],
                            child: const Center(
                              child: Icon(Icons.image_not_supported, size: 32),
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.grey[200],
                          child: const Center(
                            child: Icon(Icons.image, size: 32, color: Colors.grey),
                          ),
                        ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${product.price.toStringAsFixed(2)} €',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: IconButton(
                                onPressed: () => _addToCart(product),
                                icon: const Icon(Icons.add_shopping_cart, size: 16),
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Theme.of(context).colorScheme.primaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              onPressed: () => _toggleWishlist(product),
                              icon: Icon(
                                isInWishlist
                                    ? Icons.favorite
                                    : Icons.favorite_outline,
                                color: isInWishlist ? Colors.red : null,
                                size: 16,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
