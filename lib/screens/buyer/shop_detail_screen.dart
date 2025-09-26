import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../models/shop_model.dart';
import '../../providers/product_provider.dart';
import '../../providers/shop_follow_provider.dart';
import '../../providers/shop_provider.dart';
import '../../providers/user_provider.dart';
import '../../routes/app_routes.dart';

class ShopDetailScreen extends StatefulWidget {
  const ShopDetailScreen({super.key, required this.shopId});

  final String shopId;

  @override
  State<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends State<ShopDetailScreen> {
  late Future<_ShopDetailData?> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadData();
  }

  Future<_ShopDetailData?> _loadData() async {
    final shopProvider = context.read<ShopProvider>();
    final productProvider = context.read<ProductProvider>();

    final shop = await shopProvider.fetchShop(widget.shopId);
    if (shop == null) {
      return null;
    }
    final products = await productProvider.fetchProductsForShop(
      shop.id,
      onlyAvailable: true,
    );
    return _ShopDetailData(shop: shop, products: products);
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadData();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ShopDetailData?>(
      future: _future,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final hasError = snapshot.hasError;
        final data = snapshot.data;

        return Scaffold(
          appBar: AppBar(
            title: Text(data?.shop.name ?? 'Boutique'),
          ),
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: Builder(
              builder: (context) {
                if (isLoading && data == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (hasError) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 48),
                            const SizedBox(height: 16),
                            Text(
                              'Impossible de charger la boutique.\n${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _refresh,
                              child: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                if (data == null) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.storefront, size: 48, color: Colors.grey),
                            SizedBox(height: 16),
                            Text('Boutique introuvable.'),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                return _ShopDetailContent(
                  data: data,
                  onFollowChanged: _refresh,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _ShopDetailContent extends StatelessWidget {
  const _ShopDetailContent({required this.data, required this.onFollowChanged});

  final _ShopDetailData data;
  final VoidCallback onFollowChanged;

  @override
  Widget build(BuildContext context) {
    final shop = data.shop;
    final products = data.products;
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (shop.bannerUrl != null && shop.bannerUrl!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              shop.bannerUrl!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          )
        else
          Container(
            height: 180,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.storefront, size: 64, color: colorScheme.primary),
          ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shop.name,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    shop.description.isNotEmpty
                        ? shop.description
                        : 'Cette boutique n\'a pas encore renseigné sa description.',
                  ),
                ],
              ),
            ),
            if (shop.isPremium)
              Chip(
                avatar: const Icon(Icons.star, size: 18),
                label: const Text('Premium'),
                backgroundColor: colorScheme.primaryContainer,
              ),
          ],
        ),
        const SizedBox(height: 16),
        _FollowSection(shop: shop, onFollowChanged: onFollowChanged),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            _InfoChip(icon: Icons.shopping_bag_outlined, label: '${shop.productsCount} produits'),
            _InfoChip(icon: Icons.people_alt_outlined, label: '${shop.followersCount} abonnés'),
            if (shop.phoneNumber != null && shop.phoneNumber!.isNotEmpty)
              _InfoChip(icon: Icons.phone_outlined, label: shop.phoneNumber!),
          ],
        ),
        const SizedBox(height: 32),
        Text(
          'Produits de la boutique',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (products.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.inventory_2_outlined, size: 40, color: Colors.grey),
                SizedBox(height: 12),
                Text('Aucun produit disponible pour le moment.'),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return _ShopProductCard(product: product);
            },
          ),
      ],
    );
  }
}

class _ShopProductCard extends StatelessWidget {
  const _ShopProductCard({required this.product});

  final ProductModel product;

  void _openProduct(BuildContext context) {
    Navigator.of(context).pushNamed(
      AppRoutes.productDetail,
      arguments: product.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openProduct(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: product.primaryImage.isNotEmpty
                  ? Image.network(
                      product.primaryImage,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: Colors.grey[200],
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_not_supported, size: 40),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${product.price.toStringAsFixed(0)} €',
                    style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class _FollowSection extends StatelessWidget {
  const _FollowSection({required this.shop, required this.onFollowChanged});

  final ShopModel shop;
  final VoidCallback onFollowChanged;

  @override
  Widget build(BuildContext context) {
    return Consumer2<UserProvider, ShopFollowProvider>(
      builder: (context, userProvider, followProvider, _) {
        final user = userProvider.user;
        final isOwner = user?.uid == shop.ownerId;

        if (user == null) {
          return Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
              icon: const Icon(Icons.login),
              label: const Text('Connectez-vous pour suivre cette boutique'),
            ),
          );
        }

        if (isOwner) {
          return Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: const Icon(Icons.verified_user, size: 18),
              label: const Text('Ceci est votre boutique'),
            ),
          );
        }

        final isFollowing = followProvider.isFollowing(shop.id);
        return Row(
          children: [
            FilledButton.icon(
              onPressed: () async {
                final success = await followProvider.toggleFollow(shop.id);
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? (isFollowing
                              ? 'Boutique retirée de vos suivis.'
                              : 'Boutique ajoutée à vos suivis.')
                          : 'Impossible de mettre à jour vos suivis.',
                    ),
                    backgroundColor: success
                        ? null
                        : Theme.of(context).colorScheme.error,
                  ),
                );
                if (success) {
                  onFollowChanged();
                }
              },
              icon: Icon(isFollowing ? Icons.favorite : Icons.favorite_border),
              label: Text(isFollowing ? 'Ne plus suivre' : 'Suivre la boutique'),
            ),
          ],
        );
      },
    );
  }
}

class _ShopDetailData {
  const _ShopDetailData({required this.shop, required this.products});

  final ShopModel shop;
  final List<ProductModel> products;
}
