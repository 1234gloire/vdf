import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../providers/user_provider.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key, this.productId});

  final String? productId;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imagesController = TextEditingController();
  final _categoryController = TextEditingController();
  final _subcategoryController = TextEditingController();
  final _brandController = TextEditingController();
  final _sizeController = TextEditingController();
  final _conditionController = TextEditingController();
  final _colorController = TextEditingController();
  final _materialController = TextEditingController();
  final _genderController = TextEditingController();
  final _sellerNameController = TextEditingController();
  final _sellerLocationController = TextEditingController();
  final _tagsController = TextEditingController();

  bool _isSaving = false;
  bool _isLoadingProduct = false;
  String? _loadError;
  bool _isNegotiable = false;
  bool _isAvailable = true;

  bool get _isEditing => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadProduct();
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _imagesController.dispose();
    _categoryController.dispose();
    _subcategoryController.dispose();
    _brandController.dispose();
    _sizeController.dispose();
    _conditionController.dispose();
    _colorController.dispose();
    _materialController.dispose();
    _genderController.dispose();
    _sellerNameController.dispose();
    _sellerLocationController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _loadProduct() async {
    setState(() {
      _isLoadingProduct = true;
      _loadError = null;
    });
    final product =
        await context.read<ProductProvider>().fetchProduct(widget.productId!);
    if (!mounted) {
      return;
    }
    if (product == null) {
      setState(() {
        _loadError = 'Produit introuvable.';
        _isLoadingProduct = false;
      });
      return;
    }
    _populateFields(product);
    setState(() {
      _isLoadingProduct = false;
    });
  }

  void _populateFields(ProductModel product) {
    _titleController.text = product.title;
    _priceController.text = product.price.toStringAsFixed(2);
    _descriptionController.text = product.description;
    _imagesController.text = product.images.join('\n');
    _categoryController.text = product.category ?? '';
    _subcategoryController.text = product.subcategory ?? '';
    _brandController.text = product.brand ?? '';
    _sizeController.text = product.size ?? '';
    _conditionController.text = product.condition ?? '';
    _colorController.text = product.color ?? '';
    _materialController.text = product.material ?? '';
    _genderController.text = product.gender ?? '';
    _sellerNameController.text = product.sellerName ?? '';
    _sellerLocationController.text = product.sellerLocation ?? '';
    _tagsController.text = product.tags.join(', ');
    _isNegotiable = product.isNegotiable;
    _isAvailable = product.isAvailable;
  }

  List<String> _parseMultiline(TextEditingController controller) {
    return controller.text
        .split(RegExp('[\\n,]'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final seller = context.read<UserProvider>().user;
    if (seller == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vous devez être connecté pour continuer.')),
      );
      return;
    }
    if (seller.shopId == null || seller.shopId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Votre boutique n\'est pas encore configurée. Contactez l\'administrateur.',
          ),
        ),
      );
      return;
    }
    final title = _titleController.text.trim();
    final price = double.parse(_priceController.text.trim().replaceAll(',', '.'));
    final description = _descriptionController.text.trim();
    final images = _parseMultiline(_imagesController);
    final category = _categoryController.text.trim().isEmpty
        ? null
        : _categoryController.text.trim();
    final subcategory = _subcategoryController.text.trim().isEmpty
        ? null
        : _subcategoryController.text.trim();
    final brand = _brandController.text.trim().isEmpty
        ? null
        : _brandController.text.trim();
    final size = _sizeController.text.trim().isEmpty
        ? null
        : _sizeController.text.trim();
    final condition = _conditionController.text.trim().isEmpty
        ? null
        : _conditionController.text.trim();
    final color = _colorController.text.trim().isEmpty
        ? null
        : _colorController.text.trim();
    final material = _materialController.text.trim().isEmpty
        ? null
        : _materialController.text.trim();
    final gender = _genderController.text.trim().isEmpty
        ? null
        : _genderController.text.trim();
    final sellerName = _sellerNameController.text.trim().isEmpty
        ? (seller.shopName?.isNotEmpty == true ? seller.shopName! : seller.email)
        : _sellerNameController.text.trim();
    final sellerLocation = _sellerLocationController.text.trim().isEmpty
        ? null
        : _sellerLocationController.text.trim();
    final tags = _parseMultiline(_tagsController);

    setState(() => _isSaving = true);
    final productProvider = context.read<ProductProvider>();
    String? error;
    if (_isEditing) {
      error = await productProvider.updateProduct(widget.productId!, <String, dynamic>{
        'title': title,
        'price': price,
        'description': description,
        'images': images,
        'category': category,
        'subcategory': subcategory,
        'brand': brand,
        'size': size,
        'condition': condition,
        'color': color,
        'material': material,
        'gender': gender,
        'sellerName': sellerName,
        'sellerLocation': sellerLocation,
        'isNegotiable': _isNegotiable,
        'isAvailable': _isAvailable,
        'tags': tags,
      });
    } else {
      error = await productProvider.addProduct(
        sellerId: seller.uid,
        shopId: seller.shopId,
        title: title,
        price: price,
        description: description,
        images: images,
        category: category,
        subcategory: subcategory,
        brand: brand,
        size: size,
        condition: condition,
        color: color,
        material: material,
        gender: gender,
        sellerName: sellerName,
        sellerLocation: sellerLocation,
        isNegotiable: _isNegotiable,
        tags: tags,
        isAvailable: _isAvailable,
      );
    }
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing ? 'Produit mis à jour avec succès.' : 'Produit ajouté avec succès.',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Modifier le produit' : 'Ajouter un produit'),
      ),
      body: _isLoadingProduct
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(child: Text(_loadError!))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Titre',
                            prefixIcon: Icon(Icons.label_outline),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Le titre est requis.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _priceController,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Prix',
                            prefixIcon: Icon(Icons.euro_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Le prix est requis.';
                            }
                            final parsed =
                                double.tryParse(value.replaceAll(',', '.'));
                            if (parsed == null || parsed <= 0) {
                              return 'Saisissez un prix valide.';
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
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _imagesController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Images (urls séparées par des retours à la ligne)',
                            prefixIcon: Icon(Icons.image_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _categoryController,
                          decoration: const InputDecoration(
                            labelText: 'Catégorie',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _subcategoryController,
                          decoration: const InputDecoration(
                            labelText: 'Sous-catégorie',
                            prefixIcon: Icon(Icons.category),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _brandController,
                          decoration: const InputDecoration(
                            labelText: 'Marque',
                            prefixIcon: Icon(Icons.storefront_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _sizeController,
                                decoration: const InputDecoration(
                                  labelText: 'Taille',
                                  prefixIcon: Icon(Icons.straighten_outlined),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _conditionController,
                                decoration: const InputDecoration(
                                  labelText: 'État',
                                  prefixIcon: Icon(Icons.info_outline),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _colorController,
                                decoration: const InputDecoration(
                                  labelText: 'Couleur',
                                  prefixIcon: Icon(Icons.palette_outlined),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _materialController,
                                decoration: const InputDecoration(
                                  labelText: 'Matière',
                                  prefixIcon: Icon(Icons.texture_outlined),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _genderController,
                          decoration: const InputDecoration(
                            labelText: 'Genre',
                            prefixIcon: Icon(Icons.wc_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _sellerNameController,
                          decoration: const InputDecoration(
                            labelText: 'Nom du vendeur',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _sellerLocationController,
                          decoration: const InputDecoration(
                            labelText: 'Localisation',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _tagsController,
                          minLines: 2,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Tags (séparés par une virgule ou un retour ligne)',
                            prefixIcon: Icon(Icons.tag_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SwitchListTile.adaptive(
                          value: _isNegotiable,
                          onChanged: (value) => setState(() => _isNegotiable = value),
                          title: const Text('Prix négociable'),
                        ),
                        SwitchListTile.adaptive(
                          value: _isAvailable,
                          onChanged: (value) => setState(() => _isAvailable = value),
                          title: const Text('Disponible'),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _isSaving ? null : _submit,
                          icon: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(_isEditing ? 'Enregistrer' : 'Créer'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
