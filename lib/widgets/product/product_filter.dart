import 'package:flutter/material.dart';

class ProductFilter extends StatelessWidget {
  const ProductFilter({super.key, this.onChanged});

  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Filter products'),
      onChanged: onChanged,
    );
  }
}
