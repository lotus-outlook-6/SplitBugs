import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/widgets/category_icon_widget.dart';

class CategoryPickerScreen extends StatefulWidget {
  const CategoryPickerScreen({Key? key}) : super(key: key);

  @override
  State<CategoryPickerScreen> createState() => _CategoryPickerScreenState();
}

class _CategoryPickerScreenState extends State<CategoryPickerScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  List<ExpenseCategory> get _filteredCategories {
    if (_searchQuery.trim().isEmpty) return ExpenseCategory.categories;
    
    final query = _searchQuery.toLowerCase();
    return ExpenseCategory.categories.map((category) {
      final filteredItems = category.items
          .where((item) => item.name.toLowerCase().contains(query))
          .toList();
      return ExpenseCategory(
        name: category.name,
        color: category.color,
        items: filteredItems,
      );
    }).where((category) => category.items.isNotEmpty).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;
    final filtered = _filteredCategories;

    return Dialog(
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.8,
        width: double.maxFinite,
        child: Column(
          children: [
            // Top Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: secondaryTextColor),
                    onPressed: () {
                      FeedbackService.lightImpact();
                      Navigator.pop(context);
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      cursorColor: theme.colorScheme.primary,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search or select a category',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        filled: false,
                        fillColor: Colors.transparent,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                        hintStyle: TextStyle(color: secondaryTextColor, fontSize: 16),
                      ),
                      style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: theme.dividerColor),
            
            // List of categories
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final category = filtered[index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                        child: Text(
                          category.name.toUpperCase(),
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      ...category.items.map((item) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                FeedbackService.selectionClick();
                                Navigator.pop(context, item);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                child: Row(
                                  children: [
                                    CategoryIconWidget(
                                      item: item,
                                      size: 24,
                                      showBackground: true,
                                    ),
                                    const SizedBox(width: 16),
                                    Text(
                                      item.name,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: theme.colorScheme.onSurface,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )).toList(),
                      const SizedBox(height: 8),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
