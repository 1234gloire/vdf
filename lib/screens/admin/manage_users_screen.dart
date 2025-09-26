import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/admin_provider.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<UserModel> _searchResults = <UserModel>[];
  bool _isSearching = false;
  bool _didAttemptSearch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<AdminProvider>().loadUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh(AdminProvider provider) async {
    _clearSearch();
    await provider.loadUsers(
      role: provider.userRoleFilter,
      status: provider.userStatusFilter,
    );
  }

  Future<void> _performSearch(AdminProvider provider) async {
    final query = _searchController.text.trim();
    if (query.length < 3) {
      setState(() {
        _searchResults = <UserModel>[];
        _didAttemptSearch = true;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _didAttemptSearch = true;
    });

    try {
      final results = await provider.searchUsers(query);
      if (!mounted) {
        return;
      }
      setState(() {
        _searchResults = results;
      });
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _searchResults = <UserModel>[];
      _isSearching = false;
      _didAttemptSearch = false;
    });
  }

  Future<void> _suspendUser(AdminProvider provider, UserModel user) async {
    final reason = await _promptReason(
      title: 'Suspendre ${user.displayName}',
      confirmLabel: 'Suspendre',
      confirmColor: Colors.red,
    );
    if (reason == null || reason.trim().isEmpty) {
      return;
    }

    final success = await provider.suspendUser(user.uid, reason: reason);
    if (!mounted) {
      return;
    }
    _showSnack(success ? 'Utilisateur suspendu.' : 'Échec de la suspension.');
  }

  Future<void> _reactivateUser(AdminProvider provider, UserModel user) async {
    final success = await provider.reactivateUser(user.uid);
    if (!mounted) {
      return;
    }
    _showSnack(success ? 'Utilisateur réactivé.' : 'Impossible de réactiver.');
  }

  Future<String?> _promptReason({
    required String title,
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Motif (obligatoire)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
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
        final isLoading = provider.isLoadingUsers && provider.users.isEmpty;
        final users = _searchResults.isNotEmpty
            ? _searchResults
            : (_didAttemptSearch && _searchResults.isEmpty && _searchController.text.trim().isNotEmpty
                ? <UserModel>[]
                : provider.users);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Rechercher par email',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchController.text.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: _clearSearch,
                                  ),
                          ),
                          onSubmitted: (_) => _performSearch(provider),
                          textInputAction: TextInputAction.search,
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: _isSearching ? null : () => _performSearch(provider),
                        icon: const Icon(Icons.search),
                        label: const Text('Chercher'),
                      ),
                    ],
                  ),
                  if (_didAttemptSearch && _searchController.text.trim().length < 3)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Veuillez saisir au moins 3 caractères pour rechercher.',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _RoleFilterChip(
                        label: 'Tous',
                        value: null,
                        groupValue: provider.userRoleFilter,
                        onSelected: (value) => provider.applyUserFilters(
                          role: value,
                          status: provider.userStatusFilter,
                        ),
                      ),
                      _RoleFilterChip(
                        label: 'Acheteurs',
                        value: 'buyer',
                        groupValue: provider.userRoleFilter,
                        onSelected: (value) => provider.applyUserFilters(
                          role: value,
                          status: provider.userStatusFilter,
                        ),
                      ),
                      _RoleFilterChip(
                        label: 'Vendeurs',
                        value: 'seller',
                        groupValue: provider.userRoleFilter,
                        onSelected: (value) => provider.applyUserFilters(
                          role: value,
                          status: provider.userStatusFilter,
                        ),
                      ),
                      _RoleFilterChip(
                        label: 'Admins',
                        value: 'admin',
                        groupValue: provider.userRoleFilter,
                        onSelected: (value) => provider.applyUserFilters(
                          role: value,
                          status: provider.userStatusFilter,
                        ),
                      ),
                      DropdownButton<UserStatus?>(
                        value: provider.userStatusFilter,
                        hint: const Text('Filtrer par statut'),
                        items: const [
                          DropdownMenuItem<UserStatus?>(value: null, child: Text('Tous les statuts')),
                          DropdownMenuItem<UserStatus?>(value: UserStatus.active, child: Text('Actifs')),
                          DropdownMenuItem<UserStatus?>(value: UserStatus.pending, child: Text('En attente')),
                          DropdownMenuItem<UserStatus?>(value: UserStatus.suspended, child: Text('Suspendus')),
                          DropdownMenuItem<UserStatus?>(value: UserStatus.rejected, child: Text('Rejetés')),
                        ],
                        onChanged: (value) => provider.applyUserFilters(
                          role: provider.userRoleFilter,
                          status: value,
                        ),
                      ),
                    ],
                  ),
                  if (provider.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        provider.error!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _refresh(provider),
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : users.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              Padding(
                                padding: EdgeInsets.all(32),
                                child: Center(child: Text('Aucun utilisateur trouvé.')),
                              ),
                            ],
                          )
                        : ListView.builder(
                            itemCount: users.length,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemBuilder: (context, index) {
                              final user = users[index];
                              return _UserCard(
                                user: user,
                                onSuspend: () => _suspendUser(provider, user),
                                onReactivate: () => _reactivateUser(provider, user),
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

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.onSuspend,
    required this.onReactivate,
  });

  final UserModel user;
  final VoidCallback onSuspend;
  final VoidCallback onReactivate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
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
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
                  child: Text(
                    user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
                    style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(user.email),
                      if (user.phoneNumber != null) ...[
                        const SizedBox(height: 2),
                        Text(user.phoneNumber!),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'suspend':
                        onSuspend();
                        break;
                      case 'reactivate':
                        onReactivate();
                        break;
                    }
                  },
                  itemBuilder: (context) {
                    return [
                      if (user.status != UserStatus.suspended)
                        const PopupMenuItem<String>(
                          value: 'suspend',
                          child: Text('Suspendre'),
                        ),
                      if (user.status == UserStatus.suspended)
                        const PopupMenuItem<String>(
                          value: 'reactivate',
                          child: Text('Réactiver'),
                        ),
                    ];
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Builder(
                  builder: (context) {
                    final statusColor = _statusColor(user.status, colorScheme);
                    return Chip(
                      avatar: Icon(
                        Icons.verified_user,
                        size: 18,
                        color: statusColor,
                      ),
                      label: Text(user.statusDisplayText),
                      backgroundColor: statusColor.withValues(alpha: 0.12),
                      labelStyle: TextStyle(color: statusColor),
                    );
                  },
                ),
                Chip(
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: Text(user.role.toUpperCase()),
                ),
                if (user.isSeller)
                  Builder(
                    builder: (context) {
                      final verificationColor =
                          _verificationColor(user.sellerVerificationStatus, colorScheme);
                      return Chip(
                        avatar: const Icon(Icons.store_mall_directory_outlined, size: 18),
                        label: Text(user.sellerVerificationDisplayText),
                        backgroundColor: verificationColor.withValues(alpha: 0.12),
                        labelStyle: TextStyle(color: verificationColor),
                      );
                    },
                  ),
                if (user.isSeller && user.shopName != null && user.shopName!.isNotEmpty)
                  Chip(
                    avatar: const Icon(Icons.storefront, size: 18),
                    label: Text(user.shopName!),
                  ),
              ],
            ),
            if (user.rejectionReason != null && user.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Motif: ${user.rejectionReason}',
                style: TextStyle(color: colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(UserStatus status, ColorScheme colorScheme) {
    switch (status) {
      case UserStatus.active:
        return Colors.green;
      case UserStatus.pending:
        return Colors.orange;
      case UserStatus.suspended:
        return colorScheme.error;
      case UserStatus.rejected:
        return Colors.redAccent;
    }
  }

  Color _verificationColor(
    SellerVerificationStatus status,
    ColorScheme colorScheme,
  ) {
    switch (status) {
      case SellerVerificationStatus.approved:
        return Colors.green;
      case SellerVerificationStatus.pending:
        return Colors.orange;
      case SellerVerificationStatus.rejected:
        return colorScheme.error;
      case SellerVerificationStatus.underReview:
        return Colors.blue;
      case SellerVerificationStatus.notApplicable:
        return colorScheme.secondary;
    }
  }
}

class _RoleFilterChip extends StatelessWidget {
  const _RoleFilterChip({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onSelected,
  });

  final String label;
  final String? value;
  final String? groupValue;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: value == groupValue || (value == null && groupValue == null),
      onSelected: (_) => onSelected(value),
    );
  }
}
