import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/catalog_provider.dart';

class FiltersBottomSheet extends StatefulWidget {
  const FiltersBottomSheet({Key? key}) : super(key: key);

  @override
  State<FiltersBottomSheet> createState() => _FiltersBottomSheetState();
}

class _FiltersBottomSheetState extends State<FiltersBottomSheet> {
  late SortOption _sortOption;
  late double _maxPrice;
  late bool _showOutOfStock;

  @override
  void initState() {
    super.initState();
    final catalog = context.read<CatalogProvider>();
    _sortOption = catalog.sortOption;
    _maxPrice = catalog.maxPrice;
    _showOutOfStock = catalog.showOutOfStock;
  }

  void _apply() {
    final catalog = context.read<CatalogProvider>();
    catalog.setSortOption(_sortOption);
    catalog.setMaxPrice(_maxPrice);
    if (catalog.showOutOfStock != _showOutOfStock) {
      catalog.toggleShowOutOfStock();
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          const Text(
            'Filters & Sort',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
          ),
          const SizedBox(height: 20),

          // Sort section
          const Text(
            'SORT BY',
            style: TextStyle(
              fontWeight: FontWeight.w700, fontSize: 12,
              color: Color(0xFF999999), letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _SortChip(label: 'Default', value: SortOption.defaultSort, current: _sortOption, onTap: (v) => setState(() => _sortOption = v)),
              _SortChip(label: 'Price ↑', value: SortOption.priceAsc, current: _sortOption, onTap: (v) => setState(() => _sortOption = v)),
              _SortChip(label: 'Price ↓', value: SortOption.priceDesc, current: _sortOption, onTap: (v) => setState(() => _sortOption = v)),
              _SortChip(label: 'Top Rated', value: SortOption.rating, current: _sortOption, onTap: (v) => setState(() => _sortOption = v)),
              _SortChip(label: 'Name A–Z', value: SortOption.name, current: _sortOption, onTap: (v) => setState(() => _sortOption = v)),
            ],
          ),
          const SizedBox(height: 20),

          // Price range
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'MAX PRICE',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF999999), letterSpacing: 1),
              ),
              Text(
                '\$${_maxPrice.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFFFF69B4)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFFFF69B4),
              inactiveTrackColor: const Color(0xFFFFE0EC),
              thumbColor: const Color(0xFFFF69B4),
              overlayColor: const Color(0xFFFF69B4).withOpacity(0.2),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              trackHeight: 4,
            ),
            child: Slider(
              min: 2.0, max: 8.0, divisions: 12,
              value: _maxPrice,
              onChanged: (v) => setState(() => _maxPrice = v),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('\$2.00', style: TextStyle(fontSize: 11, color: Color(0xFFAAAAAA))),
              Text('\$8.00', style: TextStyle(fontSize: 11, color: Color(0xFFAAAAAA))),
            ],
          ),
          const SizedBox(height: 20),

          // Out of stock toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Show Out of Stock',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              GestureDetector(
                onTap: () => setState(() => _showOutOfStock = !_showOutOfStock),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 50, height: 28,
                  decoration: BoxDecoration(
                    color: _showOutOfStock ? const Color(0xFFFF69B4) : Colors.grey[300],
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 250),
                    alignment: _showOutOfStock ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      width: 22, height: 22,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Apply button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _apply,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF69B4),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text(
                'Apply Filters',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final SortOption value;
  final SortOption current;
  final ValueChanged<SortOption> onTap;

  const _SortChip({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = current == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFF69B4) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFFFF69B4) : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}
