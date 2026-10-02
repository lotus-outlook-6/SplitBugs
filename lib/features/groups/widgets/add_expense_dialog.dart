import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/screens/category_picker_screen.dart';
import 'package:splitsbug_app/features/groups/widgets/category_icon_widget.dart';

class AddExpenseDialog extends StatefulWidget {
  final GroupModel group;

  const AddExpenseDialog({Key? key, required this.group}) : super(key: key);

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  
  ExpenseItem? _selectedCategory;
  String _selectedCurrency = 'INR';
  late String _paidBy;
  List<String> _selectedMembers = [];
  bool _isEqually = true;

  @override
  void initState() {
    super.initState();
    final myName = StorageService.getString('user_name');
    final displayName = (myName != null && myName.trim().isNotEmpty) ? myName : 'Me';
    
    // Default to the current user if they are in the group, otherwise first member
    final myMemberName = widget.group.members.firstWhere(
      (m) => m.contains(displayName) && m.contains('(You)'), 
      orElse: () => widget.group.members.first
    );
    _paidBy = myMemberName;
    _selectedCurrency = widget.group.currency;
    _selectedMembers = List.from(widget.group.members);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _onDescriptionChanged(String value) {
    // Only auto-update if they haven't explicitly picked a category
    // or if we want to constantly update based on exact match.
    // Let's constantly check for exact match to auto-load SVG.
    final item = ExpenseCategory.findItemByName(value);
    if (item != null && _selectedCategory != item) {
      setState(() {
        _selectedCategory = item;
      });
    }
  }

  Future<void> _pickCategory() async {
    final result = await Navigator.push<ExpenseItem>(
      context,
      MaterialPageRoute(builder: (context) => const CategoryPickerScreen()),
    );
    if (result != null) {
      setState(() {
        _selectedCategory = result;
        _descriptionController.text = result.name;
      });
    }
  }

  void _saveExpense() {
    if (_descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    if (!_isEqually && _selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one member to split with')),
      );
      return;
    }

    final splitWith = _isEqually ? widget.group.members : _selectedMembers;
    final splitAmount = amount / splitWith.length;
    final splits = {for (var m in splitWith) m: splitAmount};

    final expense = ExpenseModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      description: _descriptionController.text.trim(),
      amount: amount,
      currency: _selectedCurrency,
      paidBy: _paidBy,
      splitWith: splitWith,
      splits: splits,
      categoryItem: _selectedCategory,
      date: DateTime.now(),
    );

    final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
    final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
    
    groupsProvider.addExpense(widget.group.id, expense, activityProvider);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Add an expense',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F1F1F),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close, color: Colors.grey, size: 24),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Description Section
              const Text(
                'Description',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F)),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  GestureDetector(
                    onTap: _pickCategory,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _selectedCategory == null
                          ? Icon(Icons.description_outlined, color: Colors.indigo.shade400, size: 24)
                          : CategoryIconWidget(item: _selectedCategory, size: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: TextField(
                        controller: _descriptionController,
                        onChanged: _onDescriptionChanged,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Dinner, Taxi, Groceries',
                          border: InputBorder.none,
                          hintStyle: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Amount Section
              const Text(
                'Amount',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F)),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCurrency,
                        icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: Colors.grey),
                        isDense: true,
                        items: ['INR (₹)', 'USD (\$)', 'EUR (€)', 'GBP (£)', 'AUD (\$)', 'CAD (\$)'].map((c) {
                          // Extract symbol for cleaner display if desired, or show full string
                          final symbolMatch = RegExp(r'\((.*?)\)').firstMatch(c);
                          final display = symbolMatch != null ? symbolMatch.group(1)! : c;
                          return DropdownMenuItem(
                            value: c,
                            child: Text(display, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedCurrency = val);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: TextField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          hintText: '0.00',
                          border: InputBorder.none,
                          hintStyle: TextStyle(fontSize: 16, color: Colors.grey.shade400),
                        ),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Paid by & Split Section
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Paid by',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F)),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              value: _paidBy,
                              icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: Colors.grey),
                              isDense: true,
                              items: widget.group.members.map((m) {
                                return DropdownMenuItem(
                                  value: m,
                                  child: Text(m, style: const TextStyle(fontSize: 14), overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _paidBy = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Split',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F)),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<bool>(
                              isExpanded: true,
                              value: _isEqually,
                              icon: const Icon(Icons.keyboard_arrow_down, size: 20, color: Colors.grey),
                              isDense: true,
                              items: const [
                                DropdownMenuItem(value: true, child: Text('Equally', style: TextStyle(fontSize: 14))),
                                DropdownMenuItem(value: false, child: Text('Exactly', style: TextStyle(fontSize: 14))),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _isEqually = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              const Divider(color: Color(0xFFE5E7EB)),
              const SizedBox(height: 20),

              // Split with section
              const Text(
                'Split with:',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F)),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.group.members.map((m) {
                  // In "Equally", everyone is implicitly selected, but we could visually show them disabled or just selected.
                  // According to the image, they are selectable. If equally is false, they select exactly.
                  // If equally is true, the user selects WHO to split equally with.
                  final isSelected = _selectedMembers.contains(m);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedMembers.remove(m);
                        } else {
                          _selectedMembers.add(m);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.grey.shade500 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? Colors.grey.shade500 : Colors.grey.shade300),
                      ),
                      child: Text(
                        m.replaceAll(' (You)', ''), // Cleanup name for chips
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              
              const SizedBox(height: 32),
              const Divider(color: Color(0xFFE5E7EB)),
              const SizedBox(height: 20),
              
              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      side: const BorderSide(color: Colors.black12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    child: const Text('Cancel', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w500, fontSize: 16)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _saveExpense,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF111111), // Solid black
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Save Expense',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
