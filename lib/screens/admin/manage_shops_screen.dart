import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/shop_model.dart';
import '../../providers/admin_provider.dart';

class ManageShopsScreen extends StatefulWidget {
  const ManageShopsScreen({super.key});

  @override
  State<ManageShopsScreen> createState() => _ManageShopsScreenState();
}

class _ManageShopsScreenState extends State<ManageShopsScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final admin = context.read<AdminProvider>();
      admin.loadShops();
      admin.loadPendingShops();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    final admin = context.read<AdminProvider>();
    await Future.wait<void>([
      admin.loadShops(refresh: true),
      admin.loadPendingShops(refresh: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des boutiques'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Actives'),
            Tab(text: 'En attente'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _ActiveShopsTab(),
          _PendingShopsTab(),
        ],
      ),
    );
  }
}

class _ActiveShopsTab extends StatelessWidget {
  const _ActiveShopsTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminProvider>(
      builder: (context, admin, _) {
        if (admin.isLoadingShops && admin.shops.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (admin.error != null && admin.shops.isEmpty) {
          return _ErrorView(message: admin.error!, onRetry: admin.loadShops);
        }

        if (admin.shops.isEmpty) {
          return const _EmptyView(message: 'Aucune boutique active.');
        }

        return RefreshIndicator(
          onRefresh: () => admin.loadShops(refresh: true),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: admin.shops.length,
            itemBuilder: (context, index) {
              final shop = admin.shops[index];
              return _ShopCard(
                shop: shop,
                onApprove: null,
                onApprovePremium: () async {
                  final success = await admin.approveShop(shop.id, premium: true);
                  if (!context.mounted) {
                    return;
                  }
                  _showSnack(context, success, successMessage: 'Boutique passée en premium.');
                },
                onPending: () => _showPendingDialog(context, shop, admin),
                onReject: () => _showRejectDialog(context, shop, admin),
                isPendingList: false,
              );
            },
          ),
        );
      },
    );
  }
}

class _PendingShopsTab extends StatelessWidget {
  const _PendingShopsTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminProvider>(
      builder: (context, admin, _) {
        if (admin.isLoadingPendingShops && admin.pendingShops.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (admin.error != null && admin.pendingShops.isEmpty) {
          return _ErrorView(message: admin.error!, onRetry: admin.loadPendingShops);
        }

        if (admin.pendingShops.isEmpty) {
          return const _EmptyView(message: 'Aucune boutique en attente.');
        }

        return RefreshIndicator(
          onRefresh: () => admin.loadPendingShops(refresh: true),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: admin.pendingShops.length,
            itemBuilder: (context, index) {
              final shop = admin.pendingShops[index];
              return _ShopCard(
                shop: shop,
                onApprove: () async {
                  final success = await admin.approveShop(shop.id);
                  if (!context.mounted) {
                    return;
                  }
                  _showSnack(context, success, successMessage: 'Boutique validée.');
                },
                onApprovePremium: () async {
                  final success = await admin.approveShop(shop.id, premium: true);
                  if (!context.mounted) {
                    return;
                  }
                  _showSnack(context, success, successMessage: 'Boutique premium validée.');
                },
                onPending: null,
                onReject: () => _showRejectDialog(context, shop, admin),
                isPendingList: true,
              );
            },
          ),
        );
      },
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({
    required this.shop,
    required this.isPendingList,
    required this.onApprove,
    required this.onApprovePremium,
    required this.onPending,
    required this.onReject,
  });

  final ShopModel shop;
  final bool isPendingList;
  final Future<void> Function()? onApprove;
  final Future<void> Function()? onApprovePremium;
  final Future<void> Function()? onPending;
  final Future<void> Function()? onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
                  child: Text(
                    shop.name.isNotEmpty ? shop.name[0].toUpperCase() : '?',
                    style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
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
                      const SizedBox(height: 4),
                      Text(shop.description.isNotEmpty ? shop.description : 'Aucune description.'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: const Icon(Icons.shopping_bag_outlined, size: 16),
                            label: Text('${shop.productsCount} produits'),
                          ),
                          Chip(
                            avatar: const Icon(Icons.people_alt_outlined, size: 16),
                            label: Text('${shop.followersCount} abonnés'),
                          ),
                          Chip(
                            label: Text('Statut: ${shop.status.name}'),
                          ),
                        ],
                      ),
                      if (shop.phoneNumber != null && shop.phoneNumber!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.phone_outlined, size: 16),
                            const SizedBox(width: 4),
                            Text(shop.phoneNumber!),
                          ],
                        ),
                      ],
                      if (shop.pendingReasons.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Motifs:',
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        ...shop.pendingReasons.map((reason) => Text('- $reason')),
                      ],
                      if (shop.verificationNotes != null && shop.verificationNotes!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text('Notes: ${shop.verificationNotes}'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (isPendingList && onApprove != null)
                  FilledButton.icon(
                    onPressed: () async => onApprove != null ? await onApprove!() : null,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Valider'),
                  ),
                if (onApprovePremium != null)
                  FilledButton.icon(
                    onPressed: () async => onApprovePremium != null ? await onApprovePremium!() : null,
                    icon: const Icon(Icons.stars),
                    label: const Text('Premium'),
                  ),
                if (!isPendingList && onPending != null)
                  OutlinedButton.icon(
                    onPressed: () async => onPending != null ? await onPending!() : null,
                    icon: const Icon(Icons.hourglass_empty),
                    label: const Text('Mettre en attente'),
                  ),
                if (onReject != null)
                  OutlinedButton.icon(
                    onPressed: () async => onReject != null ? await onReject!() : null,
                    icon: const Icon(Icons.cancel_outlined),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    label: const Text('Rejeter'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storefront, size: 48, color: Colors.grey),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _showRejectDialog(
  BuildContext context,
  ShopModel shop,
  AdminProvider admin,
) async {
  final reasonController = TextEditingController();
  final notesController = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Rejeter ${shop.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: reasonController,
            decoration: const InputDecoration(labelText: 'Motif (obligatoire)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notesController,
            decoration: const InputDecoration(labelText: 'Notes internes (optionnel)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            if (reasonController.text.trim().isEmpty) {
              return;
            }
            Navigator.of(context).pop(true);
          },
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Rejeter'),
        ),
      ],
    ),
  );

  if (result == true) {
    final success = await admin.rejectShop(
      shop.id,
      reason: reasonController.text.trim(),
      notes: notesController.text.trim().isEmpty
          ? null
          : notesController.text.trim(),
    );
    if (!context.mounted) {
      return;
    }
    _showSnack(context, success,
        successMessage: 'Boutique rejetée.', errorMessage: 'Impossible de rejeter la boutique.');
  }
}

Future<void> _showPendingDialog(
  BuildContext context,
  ShopModel shop,
  AdminProvider admin,
) async {
  final reasonController = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Mettre ${shop.name} en attente'),
      content: TextField(
        controller: reasonController,
        decoration: const InputDecoration(
          labelText: 'Motifs (séparés par des virgules)',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Mettre en attente'),
        ),
      ],
    ),
  );

  if (result == true) {
    final reasons = reasonController.text
        .split(',')
        .map((reason) => reason.trim())
        .where((reason) => reason.isNotEmpty)
        .toList();
    final success = await admin.markShopPending(shop.id, reasons: reasons);
    if (!context.mounted) {
      return;
    }
    _showSnack(context, success,
        successMessage: 'Boutique mise en attente.',
        errorMessage: 'Impossible de mettre la boutique en attente.');
  }
}

void _showSnack(
  BuildContext context,
  bool success, {
  required String successMessage,
  String errorMessage = 'Action impossible.',
}) {
  if (!context.mounted) {
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(success ? successMessage : errorMessage),
      backgroundColor:
          success ? null : Theme.of(context).colorScheme.error,
    ),
  );
}
