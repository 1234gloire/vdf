import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/product_filters_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<ProductProvider>().listenToProducts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() {
    return context.read<ProductProvider>().refresh();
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

  void _onSearchChanged(String query) {
    context
        .read<ProductProvider>()
        .updateSearchQuery(query.isEmpty ? null : query);
  }

  void _showFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const ProductFiltersSheet(),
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

  void _openSearch() {
    Navigator.of(context).pushNamed(AppRoutes.search);
  }

  void _openShopList({bool premiumOnly = false}) {
    Navigator.of(context).pushNamed(
      AppRoutes.shopList,
      arguments: premiumOnly,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Friperies'),
        actions: [
          IconButton(
            onPressed: () => _openShopList(),
            icon: const Icon(Icons.storefront_outlined),
            tooltip: 'Boutiques',
          ),
          IconButton(
            onPressed: () => _openShopList(premiumOnly: true),
            icon: const Icon(Icons.star_outline),
            tooltip: 'Boutiques premium',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: SearchBar(
                    controller: _searchController,
                    hintText: 'Rechercher des vêtements...',
                    leading: const Icon(Icons.search),
                    trailing: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                    ],
                    onChanged: _onSearchChanged,
                    onTap: _openSearch,
                    onSubmitted: (value) {
                      if (value.trim().isNotEmpty) {
                        Navigator.of(context).pushNamed(
                          AppRoutes.search,
                          arguments: value.trim(),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Consumer<ProductProvider>(
                  builder: (context, products, _) => Badge(
                    isLabelVisible: products.filters.hasActiveFilters,
                    child: IconButton(
                      onPressed: _showFilters,
                      icon: const Icon(Icons.tune),
                      tooltip: 'Filtres',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _showSortOptions,
                  icon: const Icon(Icons.sort),
                  tooltip: 'Trier',
                ),
              ],
            ),
          ),
        ),
      ),
      body: Consumer3<ProductProvider, CartProvider, WishlistProvider>(
        builder: (context, products, cart, wishlist, _) {
          if (products.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (products.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(products.errorMessage!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => products.refresh(),
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }

          if (products.products.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    products.filters.hasActiveFilters
                        ? 'Aucun produit ne correspond à vos critères'
                        : 'Aucun produit disponible pour le moment',
                    textAlign: TextAlign.center,
                  ),
                  if (products.filters.hasActiveFilters) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => products.clearFilters(),
                      child: const Text('Effacer les filtres'),
                    ),
                  ],
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: Column(
              children: [
                _ShopDiscoverCard(
                  onViewAll: () => _openShopList(),
                  onViewPremium: () => _openShopList(premiumOnly: true),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withAlpha((0.3 * 255).round()),
                  child: Text(
                    '${products.filteredCount} produit${products.filteredCount > 1 ? 's' : ''}'
                    '${products.filters.hasActiveFilters ? ' (filtré${products.filteredCount > 1 ? 's' : ''})' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (products.filters.hasActiveFilters)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        if (products.filters.category != null)
                          Chip(
                            label: Text(products.filters.category!),
                            onDeleted: () => products.updateCategory(null),
                            deleteIcon: const Icon(Icons.close, size: 16),
                          ),
                        if (products.filters.minPrice != null ||
                            products.filters.maxPrice != null)
                          Chip(
                            label: Text(
                              '${products.filters.minPrice?.toStringAsFixed(0) ?? '0'} - '
                              '${products.filters.maxPrice?.toStringAsFixed(0) ?? '∞'} €',
                            ),
                            onDeleted: () =>
                                products.updatePriceRange(null, null),
                            deleteIcon: const Icon(Icons.close, size: 16),
                          ),
                        if (products.filters.sizes.isNotEmpty)
                          Chip(
                            label: Text(
                              'Tailles: ${products.filters.sizes.join(', ')}',
                            ),
                            onDeleted: () => products.updateFilters(
                              products.filters.copyWith(sizes: <String>[]),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 16),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: products.products.length,
                    itemBuilder: (context, index) {
                      final product = products.products[index];
                      final isInWishlist = wishlist.isInWishlist(product.id);
                      return EnhancedProductCard(
                        product: product,
                        isInWishlist: isInWishlist,
                        onToggleWishlist: () => _toggleWishlist(product),
                        onAddToCart: () => _addToCart(product),
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            AppRoutes.productDetail,
                            arguments: product.id,
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ShopDiscoverCard extends StatelessWidget {
  const _ShopDiscoverCard({
    required this.onViewAll,
    required this.onViewPremium,
  });

  final VoidCallback onViewAll;
  final VoidCallback onViewPremium;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: onViewAll,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.store_mall_directory, color: colorScheme.primary, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Découvrir les boutiques',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Explorez les univers des vendeurs et trouvez des styles uniques.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: onViewAll,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Voir'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: onViewPremium,
                      icon: const Icon(Icons.star_outline, size: 18),
                      label: const Text('Premium'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EnhancedProductCard extends StatelessWidget {
  const EnhancedProductCard({
    super.key,
    required this.product,
    required this.isInWishlist,
    required this.onToggleWishlist,
    required this.onAddToCart,
    required this.onTap,
  });

  final ProductModel product;
  final bool isInWishlist;
  final VoidCallback onToggleWishlist;
  final VoidCallback onAddToCart;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: product.primaryImage.isNotEmpty
                  ? Image.network(
                      product.primaryImage,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.image_not_supported, size: 48),
                      ),
                    )
                  : Container(
                      color: Colors.grey[200],
                      child: const Icon(Icons.image, size: 48, color: Colors.grey),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.title,
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (product.condition != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getConditionColor(product.condition!)
                                .withAlpha((0.1 * 255).round()),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _getConditionColor(product.condition!)
                                  .withAlpha((0.3 * 255).round()),
                            ),
                          ),
                          child: Text(
                            product.condition!,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: _getConditionColor(product.condition!),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '${product.price.toStringAsFixed(2)} €',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      if (product.isNegotiable) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.withAlpha((0.1 * 255).round()),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Négociable',
                            style: TextStyle(fontSize: 10, color: Colors.orange),
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (product.size != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            product.size!,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (product.brand != null) ...[
                        Icon(Icons.local_offer, size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          product.brand!,
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (product.displayLocation.isNotEmpty) ...[
                        Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            product.displayLocation,
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: product.isAvailable ? onAddToCart : null,
                          icon: const Icon(Icons.add_shopping_cart, size: 16),
                          label: Text(
                            product.isAvailable ? 'Panier' : 'Indisponible',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: onToggleWishlist,
                        icon: Icon(
                          isInWishlist ? Icons.favorite : Icons.favorite_outline,
                          color: isInWishlist ? Colors.red : null,
                        ),
                        tooltip:
                            isInWishlist ? 'Retirer des favoris' : 'Ajouter aux favoris',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getConditionColor(String condition) {
    switch (condition.toLowerCase()) {
      case 'neuf avec étiquettes':
        return Colors.green;
      case 'très bon état':
        return Colors.lightGreen;
      case 'bon état':
        return Colors.orange;
      case 'état correct':
        return Colors.deepOrange;
      default:
        return Colors.grey;
    }
  }
}
