import 'package:flutter/material.dart';

class CategorySelector extends StatefulWidget {
  final String currentCategory;
  final Function(String) onCategoryChanged;
  final List<String> categories;

  const CategorySelector({
    Key? key,
    required this.currentCategory,
    required this.onCategoryChanged,
    required this.categories,
  }) : super(key: key);

  @override
  State<CategorySelector> createState() => _CategorySelectorState();
}

class _CategorySelectorState extends State<CategorySelector> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    // Scroll to the current category if it's not the first one
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollToCategory(widget.currentCategory);
    });
  }

  void scrollToCategory(String category) {
    final index = widget.categories.indexOf(category);
    if (index != -1) {
      // Delay untuk memastikan widget sudah di-render sebelum scroll
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          index * 120.0, // 120.0 karena lebar item sekarang lebih besar
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        itemCount: widget.categories.length,
        itemBuilder: (context, index) {
          final category = widget.categories[index];
          final isSelected = widget.currentCategory == category;

          return GestureDetector(
            onTap: () {
              widget.onCategoryChanged(category);
              // Tambahkan delay kecil agar perubahan kategori selesai terlebih dahulu
              Future.delayed(const Duration(milliseconds: 100), () {
                scrollToCategory(category);
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFDC2626) // Merah utama
                    : Colors.transparent, // Transparan untuk background
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFDC2626) // Merah utama saat dipilih
                      : Colors.grey.shade300, // Abu-abu saat tidak dipilih
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  category,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white // Putih saat dipilih
                        : Colors.grey.shade600, // Abu-abu saat tidak dipilih
                    fontWeight: isSelected
                        ? FontWeight.bold // Bold saat dipilih
                        : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}