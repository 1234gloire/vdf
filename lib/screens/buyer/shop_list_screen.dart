import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/shop_model.dart';
import '../../providers/shop_provider.dart';
import '../../routes/app_routes.dart';

class ShopListScreen extends StatefulWidget {
  const ShopListScreen({super.key, this.onlyPremium = false});

  final bool onlyPremium;

  @override
  State<ShopListScreen> createState() => _ShopListScreenState();
}

class _ShopListScreenState extends State<ShopListScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<ShopProvider>().loadShops(refresh: true, premiumOnly: widget.onlyPremium);
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    final provider = context.read<ShopProvider>();
    if (!provider.hasMore || provider.isLoading) {
      return;
    }
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      provider.loadShops(premiumOnly: widget.onlyPremium);
    }
  }

  Future<void> _refresh() {
    return context
        .read<ShopProvider>()
        .loadShops(refresh: true, premiumOnly: widget.onlyPremium);
  }

  void _openShop(ShopModel shop) {
    Navigator.of(context).pushNamed(
      AppRoutes.shopDetail,
      arguments: shop.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.onlyPremium ? 'Boutiques premium' : 'Boutiques'),
      ),
      body: Consumer<ShopProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.shops.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.shops.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      provider.error!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => provider.loadShops(
                        refresh: true,
                        premiumOnly: widget.onlyPremium,
                      ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: provider.shops.length + (provider.hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= provider.shops.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final shop = provider.shops[index];
                return _ShopCard(
                  shop: shop,
                  onTap: () => _openShop(shop),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop, required this.onTap});

  final ShopModel shop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (shop.bannerUrl != null && shop.bannerUrl!.isNotEmpty)
              SizedBox(
                height: 150,
                width: double.infinity,
                child: Image.network(
                  shop.bannerUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    alignment: Alignment.center,
                    child: Icon(Icons.storefront, color: colorScheme.primary, size: 48),
                  ),
                ),
              )
            else
              Container(
                height: 150,
                width: double.infinity,
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                alignment: Alignment.center,
                child: Icon(Icons.storefront, color: colorScheme.primary, size: 48),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          shop.name,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (shop.isPremium)
                        Chip(
                          avatar: const Icon(Icons.star, size: 16),
                          label: const Text('Premium'),
                          backgroundColor: colorScheme.primaryContainer,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    shop.description.isNotEmpty
                        ? shop.description
                        : 'Aucune description pour le moment.',
                    style: theme.textTheme.bodyMedium,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.shopping_bag_outlined, size: 16),
                          const SizedBox(width: 4),
                          Text('${shop.productsCount} produits'),
                        ],
                      ),
                      if (shop.phoneNumber != null && shop.phoneNumber!.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.phone_outlined, size: 16),
                            const SizedBox(width: 4),
                            Text(shop.phoneNumber!),
                          ],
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
}
