import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/shop_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/shop_provider.dart';
import '../../providers/user_provider.dart';

class SellerShopSettingsScreen extends StatefulWidget {
  const SellerShopSettingsScreen({super.key});

  @override
  State<SellerShopSettingsScreen> createState() => _SellerShopSettingsScreenState();
}

class _SellerShopSettingsScreenState extends State<SellerShopSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bannerController = TextEditingController();
  final _logoController = TextEditingController();

  ShopModel? _shop;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadShop();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    _bannerController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  Future<void> _loadShop() async {
    final user = context.read<UserProvider>().user;
    if (user?.shopId == null) {
      setState(() {
        _error = 'Votre boutique n\'est pas encore configurée.';
        _isLoading = false;
      });
      return;
    }

    final shop = await context.read<ShopProvider>().fetchShop(user!.shopId!);
    if (!mounted) {
      return;
    }
    setState(() {
      _shop = shop;
      _isLoading = false;
    });
    if (shop != null) {
      _nameController.text = shop.name;
      _descriptionController.text = shop.description;
      _phoneController.text = shop.phoneNumber ?? '';
      _bannerController.text = shop.bannerUrl ?? '';
      _logoController.text = shop.logoUrl ?? '';
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final shop = _shop;
    final user = context.read<UserProvider>().user;
    if (shop == null || user?.shopId == null) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final error = await context.read<ShopProvider>().updateShop(shop.id, <String, dynamic>{
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'phoneNumber': _phoneController.text.trim(),
      'bannerUrl': _bannerController.text.trim(),
      'logoUrl': _logoController.text.trim(),
    });

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
      _error = error;
    });

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Boutique mise à jour avec succès.')),
      );
      _loadShop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ma boutique'),
        actions: [
          Consumer<AuthProvider>(
            builder: (context, auth, _) => IconButton(
              onPressed: auth.isBusy ? null : () => auth.refreshUser(),
              icon: const Icon(Icons.refresh),
              tooltip: 'Actualiser',
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _shop == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.storefront, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          _error ??
                              'Impossible de trouver votre boutique. Contactez le support.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _loadShop,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nom de la boutique',
                            prefixIcon: Icon(Icons.storefront),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Le nom est obligatoire.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _descriptionController,
                          minLines: 3,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            hintText: 'Présentez votre univers, vos valeurs, vos produits...',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Téléphone',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _bannerController,
                          decoration: const InputDecoration(
                            labelText: 'URL bannière',
                            prefixIcon: Icon(Icons.image_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _logoController,
                          decoration: const InputDecoration(
                            labelText: 'URL logo',
                            prefixIcon: Icon(Icons.camera_alt_outlined),
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        FilledButton.icon(
                          onPressed: _isSaving ? null : _save,
                          icon: _isSaving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('Enregistrer les modifications'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
