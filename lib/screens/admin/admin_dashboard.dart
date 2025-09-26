import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/admin_service.dart';
import '../../models/product_model.dart';
import '../../models/user_model.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import 'manage_sellers_screen.dart';
import 'manage_shops_screen.dart';
import 'manage_users_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _hasInitialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasInitialized) {
      _initializeData();
      _hasInitialized = true;
    }
  }

  Future<void> _initializeData() async {
    await context.read<AdminProvider>().refreshAll();
  }

  Future<void> _refresh() async {
    await context.read<AdminProvider>().refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AdminProvider, AuthProvider>(
      builder: (context, adminProvider, authProvider, _) {
        final authEmail = authProvider.userProfile?.email ?? 'admin';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Administration'),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            elevation: 0,
            actions: [
              IconButton(
                onPressed: adminProvider.isBusy ? null : _refresh,
                icon: const Icon(Icons.refresh),
                tooltip: 'Actualiser',
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'logout':
                      _showLogoutDialog();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: [
                        const Icon(Icons.logout),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Se déconnecter ($authEmail)'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.dashboard), text: "Vue d'ensemble"),
                Tab(icon: Icon(Icons.people), text: 'Utilisateurs'),
                Tab(icon: Icon(Icons.store), text: 'Vendeurs'),
                Tab(icon: Icon(Icons.store_mall_directory), text: 'Boutiques'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(adminProvider),
              const ManageUsersScreen(),
              const ManageSellersScreen(),
              const ManageShopsScreen(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab(AdminProvider adminProvider) {
    if (adminProvider.isLoadingStats && adminProvider.stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (adminProvider.error != null && adminProvider.stats == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 56, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                adminProvider.error!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: adminProvider.isBusy ? null : _refresh,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    final stats = adminProvider.stats;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(),
            const SizedBox(height: 24),
            if (stats != null) ...[
              _buildMainStatsGrid(stats),
              const SizedBox(height: 24),
            ],
            _buildQuickActions(adminProvider),
            const SizedBox(height: 24),
            _buildPendingSellersList(adminProvider),
            const SizedBox(height: 24),
              _buildReportedProductsList(adminProvider),
              ],
            ),
          ),
    );
  }

  Widget _buildWelcomeCard() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 3,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              colorScheme.primary.withValues(alpha: 0.08),
              colorScheme.secondary.withValues(alpha: 0.08),
            ],
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.admin_panel_settings,
                color: colorScheme.onPrimary,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Panel d'administration",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Gérez les utilisateurs, validez les vendeurs et supervisez la plateforme.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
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

  Widget _buildMainStatsGrid(AdminStats stats) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.55,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      children: [
        _buildStatCard(
          title: 'Utilisateurs',
          value: '${stats.totalUsers}',
          subtitle: '+${stats.newUsersThisWeek} cette semaine',
          icon: Icons.people_alt,
          color: Colors.blueAccent,
        ),
        _buildStatCard(
          title: 'Vendeurs actifs',
          value: '${stats.totalSellers - stats.pendingSellers}',
          subtitle: '${stats.pendingSellers} en attente',
          icon: Icons.store_mall_directory,
          color: Colors.green,
        ),
        _buildStatCard(
          title: 'Produits',
          value: '${stats.totalProducts}',
          subtitle: '${stats.activeProducts} disponibles',
          icon: Icons.inventory_2,
          color: Colors.orange,
        ),
        _buildStatCard(
          title: 'Commandes',
          value: '${stats.totalOrders}',
          subtitle: 'Supervision des transactions',
          icon: Icons.shopping_cart_checkout,
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: textTheme.bodySmall?.copyWith(
                color: onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(AdminProvider adminProvider) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Actions rapides',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    title: 'Gérer les utilisateurs',
                    subtitle: 'Suspendre, activer, filtrer',
                    icon: Icons.people_alt,
                    color: Colors.blue,
                    onTap: () => _tabController.animateTo(1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickActionCard(
                    title: 'Valider vendeurs',
                    subtitle:
                        '${adminProvider.stats?.pendingSellers ?? adminProvider.pendingSellers.length} en attente',
                    icon: Icons.verified_user,
                    color: Colors.green,
                    onTap: () => _tabController.animateTo(2),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingSellersList(AdminProvider adminProvider) {
    final pendingSellers = adminProvider.pendingSellers.take(3).toList();

    if (pendingSellers.isEmpty) {
      return Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Vendeurs en attente',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('Aucun vendeur en attente de validation.'),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Vendeurs en attente',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                TextButton(
                  onPressed: () => _tabController.animateTo(2),
                  child: const Text('Voir tout'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final seller in pendingSellers)
              _PendingSellerTile(
                seller: seller,
                onTap: () => _tabController.animateTo(2),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportedProductsList(AdminProvider adminProvider) {
    final reportedProducts = adminProvider.reportedProducts.take(3).toList();

    if (reportedProducts.isEmpty) {
      return Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Produits signalés',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('Aucun produit signalé récemment.'),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Produits signalés',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            for (final product in reportedProducts)
              _ReportedProductTile(
                product: product,
                onView: () {
                  Navigator.of(context).pushNamed(
                    AppRoutes.productDetail,
                    arguments: product.id,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<AuthProvider>().signOut();
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingSellerTile extends StatelessWidget {
  const _PendingSellerTile({
    required this.seller,
    required this.onTap,
  });

  final UserModel seller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final initials = seller.displayName.isNotEmpty
        ? seller.displayName[0].toUpperCase()
        : '?';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: Colors.orange.withValues(alpha: 0.2),
        child: Text(
          initials,
          style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(seller.displayName),
      subtitle: Text(seller.email),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}

class _ReportedProductTile extends StatelessWidget {
  const _ReportedProductTile({
    required this.product,
    required this.onView,
  });

  final ProductModel product;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final hasImage = product.primaryImage.isNotEmpty;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        height: 52,
        width: 52,
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: hasImage
            ? Image.network(product.primaryImage, fit: BoxFit.cover)
            : const Icon(Icons.image_not_supported_outlined, color: Colors.redAccent),
      ),
      title: Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('Par ${product.sellerName ?? 'Vendeur inconnu'}'),
      trailing: IconButton(
        icon: const Icon(Icons.visibility_outlined),
        tooltip: 'Voir le produit',
        onPressed: onView,
      ),
    );
  }
}
