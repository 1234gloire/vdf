import 'package:flutter/material.dart';

import '../../models/product_model.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.product,
    this.showImage = false,
    this.showCondition = false,
    this.showLocation = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final ProductModel? product;
  final bool showImage;
  final bool showCondition;
  final bool showLocation;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: _buildLeading(),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: _buildSubtitle(),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  Widget? _buildLeading() {
    if (leading != null) {
      return leading;
    }
    if (showImage && product != null && product!.primaryImage.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          product!.primaryImage,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            width: 56,
            height: 56,
            color: Colors.grey[200],
            child: const Icon(Icons.image_not_supported),
          ),
        ),
      );
    }
    return null;
  }

  Widget? _buildSubtitle() {
    if (product == null) {
      return subtitle != null ? Text(subtitle!) : null;
    }
    final subtitleParts = <String>[];
    if (subtitle != null) {
      subtitleParts.add(subtitle!);
    }
    if (showCondition && product!.condition != null) {
      subtitleParts.add(product!.condition!);
    }
    if (showLocation && product!.sellerLocation != null) {
      subtitleParts.add(product!.sellerLocation!);
    }
    if (subtitleParts.isEmpty) {
      return null;
    }
    return Text(subtitleParts.join(' • '));
  }
}

class FriperyProductCard extends StatelessWidget {
  const FriperyProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onFavoriteToggle,
    this.onAddToCart,
    this.isInWishlist = false,
    this.compact = false,
  });

  final ProductModel product;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onAddToCart;
  final bool isInWishlist;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return compact ? _buildCompactCard(context) : _buildFullCard(context);
  }

  Widget _buildCompactCard(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: _buildImageWidget(),
        title: Text(
          product.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('${product.price.toStringAsFixed(2)} €'),
        trailing: _buildQuickActions(),
        onTap: onTap,
      ),
    );
  }

  Widget _buildFullCard(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (product.primaryImage.isNotEmpty)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  product.primaryImage,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.grey[200],
                    child: const Center(
                      child: Icon(Icons.image_not_supported, size: 48),
                    ),
                  ),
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
                        _buildInfoChip(
                          product.condition!,
                          _getConditionColor(product.condition!),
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (product.brand != null)
                        _buildInfoChip(product.brand!, Colors.blue),
                      if (product.color != null)
                        _buildInfoChip(product.color!, Colors.purple),
                      if (product.material != null)
                        _buildInfoChip(product.material!, Colors.brown),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (product.sellerLocation != null) ...[
                        Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            product.sellerLocation!,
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
                            product.isAvailable ? 'Ajouter au panier' : 'Indisponible',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: onFavoriteToggle,
                        icon: Icon(
                          isInWishlist ? Icons.favorite : Icons.favorite_outline,
                          color: isInWishlist ? Colors.red : null,
                        ),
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

  Widget _buildImageWidget() {
    if (product.primaryImage.isEmpty) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.image),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        product.primaryImage,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 56,
          height: 56,
          color: Colors.grey[200],
          child: const Icon(Icons.image_not_supported),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onFavoriteToggle,
          icon: Icon(
            isInWishlist ? Icons.favorite : Icons.favorite_outline,
            color: isInWishlist ? Colors.red : null,
            size: 20,
          ),
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          padding: EdgeInsets.zero,
        ),
        if (onAddToCart != null)
          IconButton(
            onPressed: product.isAvailable ? onAddToCart : null,
            icon: const Icon(Icons.add_shopping_cart, size: 20),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
          ),
      ],
    );
  }

  Widget _buildInfoChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha((0.1 * 255).round()),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha((0.3 * 255).round())),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: color,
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
