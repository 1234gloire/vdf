import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'firebase_options.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/product_provider.dart';
import 'providers/role_provider.dart';
import 'providers/shop_follow_provider.dart';
import 'providers/shop_provider.dart';
import 'providers/user_provider.dart';
import 'providers/wishlist_provider.dart';
import 'routes/app_routes.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/verify_email_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/main_navigation.dart';
import 'screens/seller/seller_navigation.dart';
import 'screens/seller/seller_verification_screen.dart';
import 'widgets/common/loading_widget.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const VDFApp());
}

class VDFApp extends StatelessWidget {
  const VDFApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, AdminProvider>(
          create: (_) => AdminProvider(),
          update: (_, auth, adminProvider) {
            final provider = adminProvider ?? AdminProvider();
            if (auth.status == AuthStatus.unauthenticated ||
                !(auth.userProfile?.isAdmin ?? false)) {
              provider.reset();
            }
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, RoleProvider>(
          create: (_) => RoleProvider(),
          update: (_, auth, roleProvider) {
            final provider = roleProvider ?? RoleProvider();
            provider.syncRole(auth.userProfile?.role);
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, UserProvider>(
          create: (_) => UserProvider(),
          update: (_, auth, userProvider) {
            final provider = userProvider ?? UserProvider();
            if (auth.status == AuthStatus.unauthenticated || auth.status == AuthStatus.initial) {
              provider.clear();
            } else {
              provider.updateUser(auth.userProfile);
            }
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProductProvider>(
          create: (_) => ProductProvider(),
          update: (_, auth, productProvider) {
            final provider = productProvider ?? ProductProvider();
            if (auth.status == AuthStatus.unauthenticated) {
              provider.reset();
            }
            return provider;
          },
        ),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProxyProvider<AuthProvider, OrderProvider>(
          create: (_) => OrderProvider(),
          update: (_, auth, orderProvider) {
            final provider = orderProvider ?? OrderProvider();
            if (auth.status == AuthStatus.unauthenticated) {
              provider.reset();
            }
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<UserProvider, WishlistProvider>(
          create: (_) => WishlistProvider(),
          update: (_, userProvider, wishlistProvider) {
            final provider = wishlistProvider ?? WishlistProvider();
            provider.attachUser(userProvider.user?.uid);
            return provider;
          },
        ),
        ChangeNotifierProvider(create: (_) => ShopProvider()),
        ChangeNotifierProxyProvider<UserProvider, ShopFollowProvider>(
          create: (_) => ShopFollowProvider(),
          update: (_, userProvider, followProvider) {
            final provider = followProvider ?? ShopFollowProvider();
            provider.attachUser(userProvider.user?.uid);
            return provider;
          },
        ),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const _RootRouter(),
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        switch (auth.status) {
          case AuthStatus.initial:
          case AuthStatus.loading:
            return const Scaffold(body: LoadingWidget());
          case AuthStatus.authenticated:
            final role = context.watch<RoleProvider>().role;
            switch (role) {
              case 'seller':
                final user = context.watch<UserProvider>().user;
                if (user == null) {
                  return const Scaffold(body: LoadingWidget());
                }
                if (!user.canSell) {
                  return SellerVerificationScreen(user: user);
                }
                return const SellerNavigation();
              case 'admin':
                return const AdminDashboardScreen();
              default:
                return const MainNavigation();
            }
          case AuthStatus.emailNotVerified:
            return const VerifyEmailScreen();
          case AuthStatus.error:
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        auth.errorMessage ?? 'Une erreur est survenue.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => context.read<AuthProvider>().signOut(),
                        child: const Text('Retour à la connexion'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          case AuthStatus.unauthenticated:
            return const LoginScreen();
        }
      },
    );
  }
}
