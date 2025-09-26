import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/product_provider.dart';

class ProductFiltersSheet extends StatefulWidget {
  const ProductFiltersSheet({super.key});

  @override
  State<ProductFiltersSheet> createState() => _ProductFiltersSheetState();
}

class _ProductFiltersSheetState extends State<ProductFiltersSheet> {
  late ProductFilters _tempFilters;
  late RangeValues _priceRange;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProductProvider>();
    _tempFilters = provider.filters;

    final minPrice = provider.minPrice;
    final maxPrice = provider.maxPrice == provider.minPrice
        ? provider.minPrice + 100
        : provider.maxPrice;

    final start = _tempFilters.minPrice ?? minPrice;
    final end = _tempFilters.maxPrice ?? maxPrice;
    _priceRange = RangeValues(start.clamp(minPrice, maxPrice), end.clamp(minPrice, maxPrice));
  }

  void _updateCategory(String? category) {
    setState(() {
      _tempFilters = _tempFilters.copyWith(category: category, subcategory: null);
    });
  }

  void _updateSubcategory(String? subcategory) {
    setState(() {
      _tempFilters = _tempFilters.copyWith(subcategory: subcategory);
    });
  }

  void _updatePriceRange(RangeValues range) {
    setState(() {
      _priceRange = range;
      _tempFilters = _tempFilters.copyWith(
        minPrice: range.start,
        maxPrice: range.end,
      );
    });
  }

  void _toggleSize(String size) {
    final sizes = List<String>.from(_tempFilters.sizes);
    if (sizes.contains(size)) {
      sizes.remove(size);
    } else {
      sizes.add(size);
    }
    setState(() {
      _tempFilters = _tempFilters.copyWith(sizes: sizes);
    });
  }

  void _toggleCondition(String condition) {
    final conditions = List<String>.from(_tempFilters.conditions);
    if (conditions.contains(condition)) {
      conditions.remove(condition);
    } else {
      conditions.add(condition);
    }
    setState(() {
      _tempFilters = _tempFilters.copyWith(conditions: conditions);
    });
  }

  void _toggleColor(String color) {
    final colors = List<String>.from(_tempFilters.colors);
    if (colors.contains(color)) {
      colors.remove(color);
    } else {
      colors.add(color);
    }
    setState(() {
      _tempFilters = _tempFilters.copyWith(colors: colors);
    });
  }

  void _toggleNegotiable() {
    setState(() {
      _tempFilters = _tempFilters.copyWith(
        isNegotiable: _tempFilters.isNegotiable == null
            ? true
            : (_tempFilters.isNegotiable! ? false : null),
      );
    });
  }

  void _applyFilters() {
    context.read<ProductProvider>().updateFilters(_tempFilters);
    Navigator.of(context).pop();
  }

  void _clearFilters() {
    final provider = context.read<ProductProvider>();
    setState(() {
      _tempFilters = const ProductFilters();
      _priceRange = RangeValues(provider.minPrice, provider.maxPrice == provider.minPrice
          ? provider.minPrice + 100
          : provider.maxPrice);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ProductProvider>();

    final minPrice = provider.minPrice;
    final maxPrice = provider.maxPrice == provider.minPrice
        ? provider.minPrice + 100
        : provider.maxPrice;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Material(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Text(
                    'Filtres',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Tout effacer'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _applyFilters,
                    child: const Text('Appliquer'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  _FilterSection(
                    title: 'Catégorie',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ProductModel.categories.map((category) {
                        final isSelected = _tempFilters.category == category;
                        return FilterChip(
                          label: Text(category),
                          selected: isSelected,
                          onSelected: (_) =>
                              _updateCategory(isSelected ? null : category),
                        );
                      }).toList(),
                    ),
                  ),
                  if (_tempFilters.category != null &&
                      ProductModel.subcategoriesByCategory
                          .containsKey(_tempFilters.category!))
                    _FilterSection(
                      title: 'Type de vêtement',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ProductModel
                            .subcategoriesByCategory[_tempFilters.category!]!
                            .map((subcategory) {
                          final isSelected = _tempFilters.subcategory == subcategory;
                          return FilterChip(
                            label: Text(subcategory),
                            selected: isSelected,
                            onSelected: (_) => _updateSubcategory(
                                isSelected ? null : subcategory),
                          );
                        }).toList(),
                      ),
                    ),
                  _FilterSection(
                    title: 'Prix (€)',
                    child: Column(
                      children: [
                        RangeSlider(
                          values: _priceRange,
                          min: minPrice,
                          max: maxPrice,
                          divisions: ((maxPrice - minPrice) ~/ 10).clamp(1, 50),
                          labels: RangeLabels(
                            '${_priceRange.start.toStringAsFixed(0)}€',
                            '${_priceRange.end.toStringAsFixed(0)}€',
                          ),
                          onChanged: _updatePriceRange,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${minPrice.toStringAsFixed(0)}€'),
                            Text(
                              '${_priceRange.start.toStringAsFixed(0)}€ - '
                              '${_priceRange.end.toStringAsFixed(0)}€',
                            ),
                            Text('${maxPrice.toStringAsFixed(0)}€'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _FilterSection(
                    title: 'Tailles',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ProductModel.sizes.map((size) {
                        final isSelected = _tempFilters.sizes.contains(size);
                        return FilterChip(
                          label: Text(size),
                          selected: isSelected,
                          onSelected: (_) => _toggleSize(size),
                        );
                      }).toList(),
                    ),
                  ),
                  _FilterSection(
                    title: 'État',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ProductModel.conditions.map((condition) {
                        final isSelected = _tempFilters.conditions.contains(condition);
                        return FilterChip(
                          label: Text(condition),
                          selected: isSelected,
                          onSelected: (_) => _toggleCondition(condition),
                        );
                      }).toList(),
                    ),
                  ),
                  _FilterSection(
                    title: 'Couleurs',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ProductModel.colors.map((color) {
                        final isSelected = _tempFilters.colors.contains(color);
                        return FilterChip(
                          label: Text(color),
                          selected: isSelected,
                          onSelected: (_) => _toggleColor(color),
                        );
                      }).toList(),
                    ),
                  ),
                  if (provider.getAvailableBrands().isNotEmpty)
                    _FilterSection(
                      title: 'Marques',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: provider
                            .getAvailableBrands()
                            .take(10)
                            .map((brand) {
                          final isSelected = _tempFilters.brands.contains(brand);
                          return FilterChip(
                            label: Text(brand),
                            selected: isSelected,
                            onSelected: (_) {
                              final brands = List<String>.from(_tempFilters.brands);
                              if (isSelected) {
                                brands.remove(brand);
                              } else {
                                brands.add(brand);
                              }
                              setState(() {
                                _tempFilters =
                                    _tempFilters.copyWith(brands: brands);
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  _FilterSection(
                    title: 'Options',
                    child: SwitchListTile(
                      title: const Text('Prix négociable uniquement'),
                      subtitle: const Text('Affiche seulement les articles négociables'),
                      value: _tempFilters.isNegotiable == true,
                      onChanged: (_) => _toggleNegotiable(),
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        child,
        const SizedBox(height: 24),
      ],
    );
  }
}
