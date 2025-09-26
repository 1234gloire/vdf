import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/wishlist_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId, this.initialProduct});

  final String productId;
  final ProductModel? initialProduct;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductModel? _product;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProduct();
    });
  }

  Future<void> _loadProduct() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final provider = context.read<ProductProvider>();
    try {
      final product = await provider.fetchProduct(widget.productId);
      if (!mounted) {
        return;
      }
      if (product == null) {
        setState(() {
          _error = 'Produit introuvable.';
          _isLoading = false;
        });
        return;
      }
      setState(() {
        _product = product;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Erreur lors du chargement du produit.';
        _isLoading = false;
      });
    }
  }

  void _addToCart(ProductModel product) {
    context.read<CartProvider>().addProduct(product);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(content: Text('${product.title} a été ajouté au panier.')),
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
                  ? '${product.title} est dans votre wishlist.'
                  : '${product.title} a été retiré de votre wishlist.'),
        ),
        backgroundColor: error == null ? null : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final providerProduct = context.select<ProductProvider, ProductModel?>(
      (provider) => provider.findById(widget.productId),
    );
    final product = providerProduct ?? _product;

    return Scaffold(
      appBar: AppBar(title: Text(product?.title ?? 'Produit')),
      body: RefreshIndicator(
        onRefresh: _loadProduct,
        child: Builder(
          builder: (context) {
            if (_isLoading && product == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_error != null && product == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.5,
                    child: Center(child: Text(_error!)),
                  ),
                ],
              );
            }
            if (product == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 200),
                  Center(child: Text('Produit introuvable.')),
                ],
              );
            }

            final wishlist = context.watch<WishlistProvider>();
            final isFavourite = wishlist.isInWishlist(product.id);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ProductImageGallery(images: product.images),
                const SizedBox(height: 16),
                Text(
                  product.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  '€${product.price.toStringAsFixed(2)}',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (product.category?.isNotEmpty == true)
                      Chip(
                        avatar: const Icon(Icons.category_outlined),
                        label: Text(product.category!),
                      ),
                    if (product.subcategory?.isNotEmpty == true)
                      Chip(label: Text(product.subcategory!)),
                    Chip(
                      avatar: const Icon(Icons.inventory_outlined),
                      label: Text(product.displayCondition),
                    ),
                    Chip(
                      avatar: const Icon(Icons.accessibility_outlined),
                      label: Text(product.displaySize),
                    ),
                    Chip(
                      avatar: const Icon(Icons.location_on_outlined),
                      label: Text(product.displayLocation),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailRow(icon: Icons.storefront_outlined, label: 'Marque', value: product.brand),
                _DetailRow(icon: Icons.palette_outlined, label: 'Couleur', value: product.color),
                _DetailRow(icon: Icons.texture_outlined, label: 'Matière', value: product.material),
                _DetailRow(icon: Icons.person_outline, label: 'Genre', value: product.gender),
                const SizedBox(height: 16),
                Text(
                  product.description.isNotEmpty
                      ? product.description
                      : 'Aucune description fournie.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (product.tags.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: product.tags
                        .map((tag) => Chip(label: Text('#$tag')))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: product.isAvailable ? () => _addToCart(product) : null,
                        icon: const Icon(Icons.add_shopping_cart_outlined),
                        label: Text(product.isAvailable
                            ? 'Ajouter au panier'
                            : 'Indisponible'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.filledTonal(
                      onPressed: () => _toggleWishlist(product),
                      icon: Icon(
                        isFavourite ? Icons.favorite : Icons.favorite_outline,
                        color: isFavourite ? Colors.red : null,
                      ),
                      tooltip: isFavourite
                          ? 'Retirer de la wishlist'
                          : 'Ajouter à la wishlist',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${product.views} vues • ${product.favorites} favoris',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProductImageGallery extends StatefulWidget {
  const _ProductImageGallery({required this.images});

  final List<String> images;

  @override
  State<_ProductImageGallery> createState() => _ProductImageGalleryState();
}

class _ProductImageGalleryState extends State<_ProductImageGallery> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images.isNotEmpty
        ? widget.images
        : <String>[];
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: images.isEmpty
                ? const _PlaceholderImage()
                : PageView.builder(
                    onPageChanged: (index) => setState(() => _currentIndex = index),
                    itemCount: images.length,
                    itemBuilder: (context, index) {
                      final image = images[index];
                      return Image.network(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _PlaceholderImage(),
                      );
                    },
                  ),
          ),
        ),
        if (images.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(images.length, (index) {
                final isActive = index == _currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 6,
                  width: isActive ? 16 : 6,
                  decoration: BoxDecoration(
                    color: isActive
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, this.value});

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label : $value',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderImage extends StatelessWidget {
  const _PlaceholderImage();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.image_outlined,
        size: 64,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
