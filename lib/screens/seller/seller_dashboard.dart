import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/order_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/user_provider.dart';
import '../../routes/app_routes.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;

    try {
      final productProvider = context.read<ProductProvider>();
      final orderProvider = context.read<OrderProvider>();
      final sellerId = context.read<UserProvider>().user?.uid;

      if (sellerId != null) {
        await Future.wait([
          productProvider.listenToProducts(sellerId: sellerId),
          orderProvider.listenToSellerOrders(sellerId),
        ]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des données: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    if (_isRefreshing) return;

    setState(() => _isRefreshing = true);

    try {
      final productProvider = context.read<ProductProvider>();
      final orderProvider = context.read<OrderProvider>();
      final sellerId = context.read<UserProvider>().user?.uid;

      if (sellerId != null) {
        await Future.wait([
          productProvider.refresh(sellerId: sellerId),
          orderProvider.listenToSellerOrders(sellerId),
        ]);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Données actualisées avec succès'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'actualisation: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord vendeur'),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _isRefreshing ? null : _refreshData,
            icon: _isRefreshing
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.refresh),
            tooltip: 'Actualiser les données',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: Consumer3<ProductProvider, OrderProvider, UserProvider>(
          builder: (context, productProvider, orderProvider, userProvider, _) {
            final user = userProvider.user;
            final sellerId = user?.uid;

            // Gestion du cas où l'utilisateur n'est pas connecté
            if (user == null) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_off, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'Utilisateur non connecté',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Veuillez vous connecter pour accéder au tableau de bord',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            // Filtrage sécurisé des produits
            final sellerProducts = productProvider.allProducts
                .where((product) => product.sellerId == sellerId)
                .toList();

            final pendingOrders = orderProvider.pendingOrdersCount;
            final deliveredOrders = orderProvider.deliveredOrdersCount;

            // Gestion des états de chargement
            final isLoadingProducts = productProvider.isLoading;
            final isLoadingOrders = orderProvider.isLoading;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildWelcomeSection(context, user.email ?? 'Vendeur'),
                const SizedBox(height: 24),
                _buildStatsSection(
                  context,
                  sellerProducts: sellerProducts,
                  pendingOrders: pendingOrders,
                  deliveredOrders: deliveredOrders,
                  isLoadingProducts: isLoadingProducts,
                  isLoadingOrders: isLoadingOrders,
                ),
                const SizedBox(height: 24),
                _buildQuickActionsSection(context),
                if (sellerProducts.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _buildRecentProductsSection(context, sellerProducts),
                ],
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.addProduct),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau produit'),
        tooltip: 'Ajouter un nouveau produit',
      ),
    );
  }

  Widget _buildWelcomeSection(BuildContext context, String userEmail) {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Bonjour';
    } else if (hour < 18) {
      greeting = 'Bon après-midi';
    } else {
      greeting = 'Bonsoir';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
              child: Icon(
                Icons.store,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$greeting !',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userEmail,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection(
      BuildContext context, {
        required List<dynamic> sellerProducts,
        required int pendingOrders,
        required int deliveredOrders,
        required bool isLoadingProducts,
        required bool isLoadingOrders,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aperçu de votre activité',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWideScreen = constraints.maxWidth > 600;
            final crossAxisCount = isWideScreen ? 4 : 2;
            final childAspectRatio = isWideScreen ? 1.2 : 1.0;

            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: crossAxisCount,
              childAspectRatio: childAspectRatio,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _DashboardStatCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Produits',
                  value: isLoadingProducts ? '...' : sellerProducts.length.toString(),
                  color: Colors.blue,
                  isLoading: isLoadingProducts,
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.manageProducts),
                ),
                _DashboardStatCard(
                  icon: Icons.pending_actions_outlined,
                  label: 'En attente',
                  value: isLoadingOrders ? '...' : pendingOrders.toString(),
                  color: Colors.orange,
                  isLoading: isLoadingOrders,
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.sellerOrders),
                ),
                _DashboardStatCard(
                  icon: Icons.check_circle_outline,
                  label: 'Livrées',
                  value: isLoadingOrders ? '...' : deliveredOrders.toString(),
                  color: Colors.green,
                  isLoading: isLoadingOrders,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildQuickActionsSection(BuildContext context) {
    final actions = [
      _QuickActionData(
        icon: Icons.add_box_outlined,
        title: 'Ajouter un produit',
        subtitle: 'Créez une nouvelle fiche produit',
        route: AppRoutes.addProduct,
      ),
      _QuickActionData(
        icon: Icons.storefront_outlined,
        title: 'Ma boutique',
        subtitle: 'Personnalisez votre vitrine',
        route: AppRoutes.sellerShopSettings,
      ),
      _QuickActionData(
        icon: Icons.bar_chart_outlined,
        title: 'Performances',
        subtitle: 'Analysez vos ventes',
        onTap: () {
          // TODO: Implémenter la navigation vers les analytics
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Fonctionnalité en cours de développement'),
            ),
          );
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Actions rapides',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...actions.map((action) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                child: Icon(action.icon, color: Theme.of(context).primaryColor),
              ),
              title: Text(action.title),
              subtitle: Text(action.subtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: action.onTap ?? () {
                if (action.route != null) {
                  Navigator.of(context).pushNamed(action.route!);
                }
              },
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildRecentProductsSection(BuildContext context, List<dynamic> products) {
    final recentProducts = products.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Produits récents',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.manageProducts),
              child: const Text('Voir tout'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...recentProducts.map((product) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.grey[200],
              child: const Icon(Icons.image, color: Colors.grey),
            ),
            title: Text(product.name ?? 'Produit sans nom'),
            subtitle: Text('${product.price?.toStringAsFixed(2) ?? '0'}€'),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                // TODO: Navigation vers l'édition du produit
              },
            ),
          ),
        )),
      ],
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  const _DashboardStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
    this.isLoading = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final content = Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                if (isLoading) ...[
                  const Spacer(),
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );

    return onTap != null
        ? InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: content,
    )
        : content;
  }
}

class _QuickActionData {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? route;
  final VoidCallback? onTap;

  const _QuickActionData({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.route,
    this.onTap,
  });
}