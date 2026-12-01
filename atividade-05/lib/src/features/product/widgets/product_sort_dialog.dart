import 'package:flutter/material.dart';
import 'package:vendas_app/src/features/product/product_viewmodel.dart';

Future<void> showProductSortDialog(BuildContext context, ProductViewModel viewModel) async {
  final selected = await showDialog<ProductSort>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: const Text('Ordenar por:'),
      children: [
        for (final option in const {
          ProductSort.nameAscending: 'Nome (A-Z)',
          ProductSort.nameDescending: 'Nome (Z-A)',
          ProductSort.priceAscending: 'Preço (menor para maior)',
          ProductSort.priceDescending: 'Preço (maior para menor)',
        }.entries)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, option.key),
            child: Text(option.value),
          ),
      ],
    ),
  );
  if (selected != null && context.mounted) {
    viewModel.sortProducts(selected);
  }
}
