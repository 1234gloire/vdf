import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/product_filters_sheet.dart';
import '../../widgets/product/product_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  final List<String> _popularSearches = <String>[
    'Jeans',
    'Robe',
    'T-shirt',
    'Sneakers',
    'Veste',
    'Sac à main',
    'Pull',
    'Chemise',
    'Manteau',
  ];
  final List<String> _recentSearches = <String>[];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) {
      _searchController.text = widget.initialQuery!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _performSearch(widget.initialQuery!);
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    final normalized = query.trim();
    if (normalized.isEmpty) {
      return;
    }
    setState(() {
      _recentSearches.remove(normalized);
      _recentSearches.insert(0, normalized);
      if (_recentSearches.length > 10) {
        _recentSearches.removeLast();
      }
    });
    context.read<ProductProvider>().updateSearchQuery(normalized);
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<ProductProvider>().updateSearchQuery(null);
    _searchFocusNode.requestFocus();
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

  void _showFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const ProductFiltersSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: SearchBar(
          controller: _searchController,
          focusNode: _searchFocusNode,
          hintText: 'Rechercher des vêtements...',
          leading: const Icon(Icons.search),
          trailing: [
            if (_searchController.text.isNotEmpty)
              IconButton(
                onPressed: _clearSearch,
                icon: const Icon(Icons.clear),
              ),
          ],
          onSubmitted: _performSearch,
          onChanged: (query) {
            Future.delayed(const Duration(milliseconds: 400), () {
              if (_searchController.text == query && query.length > 2) {
                _performSearch(query);
              }
            });
          },
        ),
        actions: [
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
        ],
      ),
      body: Consumer3<ProductProvider, CartProvider, WishlistProvider>(
        builder: (context, products, cart, wishlist, _) {
          final hasQuery = _searchController.text.trim().isNotEmpty;
          if (!hasQuery) {
            return _buildSearchSuggestions();
          }
          if (products.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (products.products.isEmpty) {
            return _buildNoResults();
          }
          return _buildSearchResults(products, wishlist);
        },
      ),
    );
  }

  Widget _buildSearchSuggestions() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_recentSearches.isNotEmpty) ...[
          const Text(
            'Recherches récentes',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recentSearches.map((search) {
              return ActionChip(
                avatar: const Icon(Icons.history, size: 18),
                label: Text(search),
                onPressed: () {
                  _searchController.text = search;
                  _performSearch(search);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
        const Text(
          'Recherches populaires',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _popularSearches.map((search) {
            return ActionChip(
              avatar: const Icon(Icons.trending_up, size: 18),
              label: Text(search),
              onPressed: () {
                _searchController.text = search;
                _performSearch(search);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        const Text(
          'Parcourir par catégorie',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...ProductModel.categories.map((category) {
          return Card(
            child: ListTile(
              leading: _getCategoryIcon(category),
              title: Text(category),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                context.read<ProductProvider>().updateCategory(category);
                Navigator.of(context).pop();
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildNoResults() {
    final query = _searchController.text.trim();
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            'Aucun résultat pour "$query"',
            style: const TextStyle(fontSize: 18),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Essayez avec d\'autres mots-clés ou supprimez certains filtres',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _clearSearch,
                child: const Text('Effacer la recherche'),
              ),
              OutlinedButton(
                onPressed: () {
                  context.read<ProductProvider>().clearFilters();
                },
                child: const Text('Supprimer les filtres'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(ProductProvider products, WishlistProvider wishlist) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withAlpha((0.3 * 255).round()),
          child: Text(
            '${products.filteredCount} résultat${products.filteredCount > 1 ? 's' : ''} '
            'pour "${_searchController.text.trim()}"',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: products.products.length,
            itemBuilder: (context, index) {
              final product = products.products[index];
              final isInWishlist = wishlist.isInWishlist(product.id);
              return FriperyProductCard(
                product: product,
                isInWishlist: isInWishlist,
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
          ),
        ),
      ],
    );
  }

  Icon _getCategoryIcon(String category) {
    switch (category) {
      case 'Homme':
        return const Icon(Icons.person);
      case 'Femme':
        return const Icon(Icons.person_outline);
      case 'Enfant':
        return const Icon(Icons.child_care);
      case 'Accessoires':
        return const Icon(Icons.watch);
      case 'Chaussures':
        return const Icon(Icons.directions_run);
      case 'Sacs':
        return const Icon(Icons.shopping_bag);
      default:
        return const Icon(Icons.category);
    }
  }
}
