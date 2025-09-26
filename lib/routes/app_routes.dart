import 'package:flutter/material.dart';

import '../screens/admin/admin_dashboard.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/verify_email_screen.dart';
import '../screens/buyer/product_detail_screen.dart';
import '../screens/buyer/product_list_screen.dart';
import '../screens/buyer/search_screen.dart';
import '../screens/buyer/shop_detail_screen.dart';
import '../screens/buyer/shop_list_screen.dart';
import '../screens/main_navigation.dart';
import '../screens/seller/add_product_screen.dart';
import '../screens/seller/manage_products_screen.dart';
import '../screens/seller/seller_analytics_screen.dart';
import '../screens/seller/seller_orders_screen.dart';
import '../screens/seller/shop_settings_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyEmail = '/verify-email';
  static const String productDetail = '/product-detail';
  static const String addProduct = '/seller/products/add';
  static const String editProduct = '/seller/products/edit';
  static const String manageProducts = '/seller/products';
  static const String sellerOrders = '/seller/orders';
  static const String sellerAnalytics = '/seller/analytics';
  static const String sellerShopSettings = '/seller/shop/settings';
  static const String adminDashboard = '/admin';
  static const String search = '/search';
  static const String productList = '/products/list';
  static const String shopList = '/shops';
  static const String shopDetail = '/shops/detail';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute<void>(
          builder: (_) => const MainNavigation(),
        );
      case login:
        return MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
        );
      case register:
        return MaterialPageRoute<void>(
          builder: (_) => const RegisterScreen(),
        );
      case forgotPassword:
        return MaterialPageRoute<void>(
          builder: (_) => const ForgotPasswordScreen(),
        );
      case verifyEmail:
        return MaterialPageRoute<void>(
          builder: (_) => const VerifyEmailScreen(),
        );
      case productDetail:
        final productId = settings.arguments as String?;
        if (productId == null) {
          return _errorRoute('Identifiant produit manquant.');
        }
        return MaterialPageRoute<void>(
          builder: (_) => ProductDetailScreen(productId: productId),
        );
      case addProduct:
        return MaterialPageRoute<void>(
          builder: (_) => const AddProductScreen(),
        );
      case editProduct:
        final productId = settings.arguments as String?;
        if (productId == null) {
          return _errorRoute('Identifiant produit manquant.');
        }
        return MaterialPageRoute<void>(
          builder: (_) => AddProductScreen(productId: productId),
        );
      case manageProducts:
        return MaterialPageRoute<void>(
          builder: (_) => const ManageProductsScreen(),
        );
      case sellerOrders:
        return MaterialPageRoute<void>(
          builder: (_) => const SellerOrdersScreen(),
        );
      case sellerAnalytics:
        return MaterialPageRoute<void>(
          builder: (_) => const SellerAnalyticsScreen(),
        );
      case sellerShopSettings:
        return MaterialPageRoute<void>(
          builder: (_) => const SellerShopSettingsScreen(),
        );
      case adminDashboard:
        return MaterialPageRoute<void>(
          builder: (_) => const AdminDashboardScreen(),
        );
      case search:
        final initialQuery = settings.arguments as String?;
        return MaterialPageRoute<void>(
          builder: (_) => SearchScreen(initialQuery: initialQuery),
        );
      case shopList:
        final premiumOnly = settings.arguments as bool? ?? false;
        return MaterialPageRoute<void>(
          builder: (_) => ShopListScreen(onlyPremium: premiumOnly),
        );
      case shopDetail:
        final shopId = settings.arguments as String?;
        if (shopId == null) {
          return _errorRoute('Identifiant boutique manquant.');
        }
        return MaterialPageRoute<void>(
          builder: (_) => ShopDetailScreen(shopId: shopId),
        );
      case productList:
        final args = settings.arguments as ProductListRouteArgs?;
        if (args == null) {
          return _errorRoute('Paramètres manquants pour la liste de produits.');
        }
        return MaterialPageRoute<void>(
          builder: (_) => ProductListScreen(
            title: args.title,
            type: args.type,
            categoryFilter: args.categoryFilter,
            sellerFilter: args.sellerFilter,
            showFilters: args.showFilters,
            showSort: args.showSort,
            emptyMessage: args.emptyMessage,
            emptyIcon: args.emptyIcon,
          ),
        );
      default:
        return _errorRoute('Aucune route pour "${settings.name ?? 'inconnue'}"');
    }
  }

  static Route<dynamic> _errorRoute(String message) {
    return MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Page non trouvée')),
        body: Center(child: Text(message)),
      ),
    );
  }
}

class ProductListRouteArgs {
  const ProductListRouteArgs({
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
}
