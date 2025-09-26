import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/admin_provider.dart';

class ManageSellersScreen extends StatefulWidget {
  const ManageSellersScreen({super.key});

  @override
  State<ManageSellersScreen> createState() => _ManageSellersScreenState();
}

class _ManageSellersScreenState extends State<ManageSellersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<AdminProvider>().loadPendingSellers();
    });
  }

  Future<void> _refresh(AdminProvider provider) async {
    await provider.loadPendingSellers();
  }

  Future<void> _approveSeller(AdminProvider provider, UserModel seller) async {
    final notes = await _promptNotes(
      title: 'Valider ${seller.displayName}',
      hintText: 'Notes de vérification (optionnel)',
      confirmLabel: 'Valider',
      confirmColor: Colors.green,
    );
    final success = await provider.approveSeller(seller.uid, notes: notes?.trim().isEmpty == true ? null : notes);
    if (!mounted) {
      return;
    }
    _showSnack(success ? 'Vendeur validé.' : 'Impossible de valider.');
  }

  Future<void> _rejectSeller(AdminProvider provider, UserModel seller) async {
    final reason = await _promptNotes(
      title: 'Rejeter ${seller.displayName}',
      hintText: 'Motif du rejet (obligatoire)',
      confirmLabel: 'Rejeter',
      confirmColor: Colors.red,
      requiredInput: true,
    );
    if (reason == null) {
      return;
    }
    final notes = await _promptNotes(
      title: 'Notes internes (optionnel)',
      hintText: 'Ajouter des notes internes (optionnel)',
      confirmLabel: 'Enregistrer',
      confirmColor: Colors.blueGrey,
      allowEmpty: true,
    );
    final success = await provider.rejectSeller(
      seller.uid,
      reason: reason,
      notes: notes?.trim().isEmpty == true ? null : notes,
    );
    if (!mounted) {
      return;
    }
    _showSnack(success ? 'Vendeur rejeté.' : 'Échec du rejet.');
  }

  Future<void> _markUnderReview(AdminProvider provider, UserModel seller) async {
    final notes = await _promptNotes(
      title: 'Mettre ${seller.displayName} sous révision',
      hintText: 'Notes de suivi (obligatoire)',
      confirmLabel: 'Mettre sous révision',
      confirmColor: Colors.orange,
      requiredInput: true,
    );
    if (notes == null) {
      return;
    }
    final success = await provider.putSellerUnderReview(seller.uid, notes: notes);
    if (!mounted) {
      return;
    }
    _showSnack(success ? 'Vendeur mis sous révision.' : 'Impossible de modifier le statut.');
  }

  Future<String?> _promptNotes({
    required String title,
    required String hintText,
    required String confirmLabel,
    required Color confirmColor,
    bool requiredInput = false,
    bool allowEmpty = false,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: hintText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (requiredInput && text.isEmpty) {
                return;
              }
              if (allowEmpty) {
                Navigator.of(context).pop(text);
              } else {
                Navigator.of(context).pop(text.isEmpty ? null : text);
              }
            },
            style: FilledButton.styleFrom(backgroundColor: confirmColor),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminProvider>(
      builder: (context, provider, _) {
        final isLoading = provider.isLoadingPendingSellers && provider.pendingSellers.isEmpty;
        final sellers = provider.pendingSellers;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${sellers.length} vendeur${sellers.length > 1 ? 's' : ''} en attente',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (provider.isPerformingAction)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  IconButton(
                    onPressed: provider.isLoadingPendingSellers
                        ? null
                        : () => provider.loadPendingSellers(),
                    tooltip: 'Actualiser',
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            if (provider.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(
                  provider.error!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _refresh(provider),
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : sellers.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              Padding(
                                padding: EdgeInsets.all(32),
                                child: Center(
                                  child: Text('Aucun vendeur en attente de validation.'),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: sellers.length,
                            itemBuilder: (context, index) {
                              final seller = sellers[index];
                              return _SellerCard(
                                seller: seller,
                                onApprove: () => _approveSeller(provider, seller),
                                onReject: () => _rejectSeller(provider, seller),
                                onUnderReview: () => _markUnderReview(provider, seller),
                              );
                            },
                          ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SellerCard extends StatelessWidget {
  const _SellerCard({
    required this.seller,
    required this.onApprove,
    required this.onReject,
    required this.onUnderReview,
  });

  final UserModel seller;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onUnderReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.orange.withValues(alpha: 0.1),
                  child: Text(
                    seller.displayName.isNotEmpty ? seller.displayName[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (seller.shopName != null && seller.shopName!.isNotEmpty) ...[
                        Text(
                          seller.shopName!,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        seller.displayName,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(seller.email),
                      if (seller.phoneNumber != null && seller.phoneNumber!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(seller.phoneNumber!),
                      ],
                      if (seller.shopPhoneNumber != null && seller.shopPhoneNumber!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('Boutique: ${seller.shopPhoneNumber!}'),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        seller.fullAddress,
                        style: theme.textTheme.bodySmall,
                      ),
                      if (seller.shopDescription != null && seller.shopDescription!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          seller.shopDescription!,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  children: [
                    Chip(
                      label: Text(seller.statusDisplayText),
                      backgroundColor: Colors.orange.withValues(alpha: 0.12),
                      labelStyle: const TextStyle(color: Colors.orange),
                    ),
                    if (seller.sellerDocuments.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Chip(
                          avatar: const Icon(Icons.attach_file, size: 18),
                          label: Text('${seller.sellerDocuments.length} document(s)'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            if (seller.verificationNotes != null && seller.verificationNotes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Notes: ${seller.verificationNotes}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (seller.rejectionReason != null && seller.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Dernier motif: ${seller.rejectionReason}',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.check_circle_outline),
                  style: FilledButton.styleFrom(backgroundColor: Colors.green),
                  label: const Text('Valider'),
                ),
                OutlinedButton.icon(
                  onPressed: onUnderReview,
                  icon: const Icon(Icons.rate_review_outlined),
                  label: const Text('Sous révision'),
                ),
                OutlinedButton.icon(
                  onPressed: onReject,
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
