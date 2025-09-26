import 'package:flutter/material.dart';

import 'manage_products_screen.dart';
import 'seller_analytics_screen.dart';
import 'seller_dashboard.dart';
import 'seller_orders_screen.dart';
import '../../routes/app_routes.dart';

class SellerNavigation extends StatefulWidget {
  const SellerNavigation({super.key});

  @override
  State<SellerNavigation> createState() => _SellerNavigationState();
}

class _SellerNavigationState extends State<SellerNavigation> {
  int _currentIndex = 0;

  late final List<_SellerNavItem> _pages = <_SellerNavItem>[
    const _SellerNavItem(
      label: 'Tableau de bord',
      icon: Icons.dashboard_outlined,
      page: SellerDashboardScreen(),
    ),
    const _SellerNavItem(
      label: 'Commandes',
      icon: Icons.receipt_long_outlined,
      page: SellerOrdersScreen(),
    ),
    const _SellerNavItem(
      label: 'Produits',
      icon: Icons.inventory_2_outlined,
      page: ManageProductsScreen(),
    ),
    const _SellerNavItem(
      label: 'Statistiques',
      icon: Icons.bar_chart_outlined,
      page: SellerAnalyticsScreen(),
    ),
  ];

  void _onItemTapped(int index) {
    if (_currentIndex == index) {
      return;
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages.map((item) => item.page).toList(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onItemTapped,
        destinations: _pages
            .map(
              (item) => NavigationDestination(
                icon: Icon(item.icon),
                label: item.label,
              ),
            )
            .toList(),
      ),
      floatingActionButton: _currentIndex == 2
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.addProduct),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un produit'),
            )
          : null,
    );
  }
}

class _SellerNavItem {
  const _SellerNavItem({
    required this.label,
    required this.icon,
    required this.page,
  });

  final String label;
  final IconData icon;
  final Widget page;
}
