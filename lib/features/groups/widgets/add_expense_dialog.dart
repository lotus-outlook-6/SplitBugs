import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/math_expression_evaluator.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/screens/category_picker_screen.dart';
import 'package:splitsbug_app/features/groups/widgets/category_icon_widget.dart';
import 'package:splitsbug_app/core/widgets/custom_dropdown_field.dart';

class AddExpenseDialog extends StatefulWidget {
  final GroupModel group;

  const AddExpenseDialog({super.key, required this.group});

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog>
    with SingleTickerProviderStateMixin {
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _amountFocusNode = FocusNode();
  late final AnimationController _amountMorphController;

  String _morphFromText = '';
  String _morphToText = '';
  bool _isMorphingAmount = false;
  
  ExpenseItem? _selectedCategory;
  bool _isManuallySelectedCategory = false;
  String _selectedCurrency = 'INR (₹)';
  late String _paidBy;
  List<String> _selectedMembers = [];
  bool _isEqually = true;

  String _getCurrencySymbol(String currency) {
    if (currency.contains('AUD') || currency.contains('A\$')) return 'A\$';
    if (currency.contains('CAD') || currency.contains('C\$')) return 'C\$';
    final match = RegExp(r'\((.*?)\)').firstMatch(currency);
    return match != null ? match.group(1)! : currency;
  }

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
    
    const available = ['USD (\$)', 'EUR (€)', 'GBP (£)', 'INR (₹)', 'AUD (\$)', 'CAD (\$)'];
    final initialCurrency = widget.group.currency;
    _selectedCurrency = available.firstWhere(
      (c) => c.contains(initialCurrency) || initialCurrency.contains(_getCurrencySymbol(c)),
      orElse: () => 'INR (₹)',
    );
    _selectedMembers = List.from(widget.group.members);

    _amountMorphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
          if (mounted && _isMorphingAmount) {
            setState(() => _isMorphingAmount = false);
          }
        }
      });

    _amountFocusNode.addListener(_handleAmountFocusChange);
  }

  void _handleAmountFocusChange() {
    if (_amountFocusNode.hasFocus) {
      if (_isMorphingAmount) {
        _amountMorphController.stop();
        setState(() => _isMorphingAmount = false);
      }
      return;
    }
    _evaluateAmountExpression(animate: true);
  }

  void _evaluateAmountExpression({required bool animate}) {
    final raw = _amountController.text.trim();
    if (raw.isEmpty || !MathExpressionEvaluator.isExpression(raw)) return;

    final formatted = MathExpressionEvaluator.evaluateToFormattedString(raw);
    if (formatted == null) return;

    _amountController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );

    if (animate && raw != formatted && mounted) {
      setState(() {
        _morphFromText = raw;
        _morphToText = formatted;
        _isMorphingAmount = true;
      });
      _amountMorphController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _amountFocusNode.removeListener(_handleAmountFocusChange);
    _amountFocusNode.dispose();
    _amountMorphController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _onDescriptionChanged(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      if (_selectedCategory != null || _isManuallySelectedCategory) {
        setState(() {
          _selectedCategory = null;
          _isManuallySelectedCategory = false;
        });
      }
      return;
    }

    // If manually selected, modifying or adding text does not change the svg.
    // It will only revert to default if the text field is cleared.
    if (_isManuallySelectedCategory) {
      return;
    }

    final item = ExpenseCategory.findItemByName(trimmed);
    if (item != null) {
      if (_selectedCategory != item) {
        setState(() {
          _selectedCategory = item;
        });
      }
    } else {
      if (_selectedCategory != null) {
        setState(() {
          _selectedCategory = null;
        });
      }
    }
  }

  Future<void> _pickCategory() async {
    FeedbackService.lightImpact();
    final result = await showGeneralDialog<ExpenseItem>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'CategoryPicker',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const CategoryPickerScreen();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 0.35), // Rises up from below
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: FadeTransition(
            opacity: curvedAnimation,
            child: child,
          ),
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedCategory = result;
        _isManuallySelectedCategory = true;
        _descriptionController.text = result.name;
        _descriptionController.selection = TextSelection.fromPosition(
          TextPosition(offset: _descriptionController.text.length),
        );
      });
    }
  }

  void _saveExpense() {
    _evaluateAmountExpression(animate: false);

    if (_descriptionController.text.trim().isEmpty) {
      FeedbackService.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      FeedbackService.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    if (!_isEqually && _selectedMembers.isEmpty) {
      FeedbackService.mediumImpact();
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
      currency: _getCurrencySymbol(_selectedCurrency),
      paidBy: _paidBy,
      splitWith: splitWith,
      splits: splits,
      categoryItem: _selectedCategory,
      date: DateTime.now(),
    );

    final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
    final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
    
    groupsProvider.addExpense(widget.group.id, expense, activityProvider);
    FeedbackService.playExpenseAdded();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;
    final itemTextColor = theme.brightness == Brightness.dark ? Colors.white : Colors.black;
    final itemHintColor = theme.brightness == Brightness.dark ? Colors.grey.shade400 : Colors.black54;

    final mediaQuery = MediaQuery.of(context);
    final topInset = math.max(12.0, mediaQuery.viewPadding.top + 8.0);
    final availableHeight =
        (mediaQuery.size.height - mediaQuery.viewInsets.bottom - topInset - 16.0)
            .clamp(240.0, 680.0);

    return Dialog(
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      insetPadding: EdgeInsets.fromLTRB(16, topInset, 16, 12),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sticky Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Add an expense',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: itemTextColor,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: secondaryTextColor, size: 20),
                      splashRadius: 20,
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      onPressed: () {
                        FeedbackService.lightImpact();
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: theme.dividerColor),

              // Scrollable Middle Fields
              Flexible(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [

              // Description Section
              Text(
                'Description',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: itemTextColor),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _pickCategory,
                      borderRadius: BorderRadius.circular(8),
                      child: CategoryIconWidget(
                        item: _selectedCategory,
                        size: 22,
                        containerSize: 46,
                        borderRadius: 8,
                        animate: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        border: Border.all(color: theme.dividerColor),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.centerLeft,
                      child: TextField(
                        controller: _descriptionController,
                        cursorColor: theme.colorScheme.primary,
                        onChanged: _onDescriptionChanged,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9 ]')),
                        ],
                        decoration: InputDecoration(
                          hintText: 'e.g. Dinner, Taxi, Groceries',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          filled: false,
                          fillColor: Colors.transparent,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                          hintStyle: TextStyle(color: itemHintColor, fontSize: 15),
                        ),
                        style: TextStyle(fontSize: 15, color: itemTextColor),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Amount Section
              Text(
                'Amount',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: itemTextColor),
              ),
              const SizedBox(height: 6),
              Container(
                height: 46,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border.all(color: theme.dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    CustomDropdownField<String>(
                      value: _selectedCurrency,
                      items: const ['USD (\$)', 'EUR (€)', 'GBP (£)', 'INR (₹)', 'AUD (\$)', 'CAD (\$)'],
                      itemLabel: (c) => c,
                      menuWidth: 120,
                      onChanged: (val) {
                        setState(() => _selectedCurrency = val);
                      },
                      customTriggerBuilder: (isOpen) => Container(
                        width: 68,
                        height: 46,
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _getCurrencySymbol(_selectedCurrency),
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: itemTextColor),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              turns: isOpen ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeInOutCubic,
                              child: Icon(Icons.keyboard_arrow_down, size: 18, color: itemTextColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 46,
                      color: theme.dividerColor,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            TextField(
                              controller: _amountController,
                              focusNode: _amountFocusNode,
                              cursorColor: theme.colorScheme.primary,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.done,
                              autocorrect: false,
                              enableSuggestions: false,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9+\-*/().\s×÷−]'),
                                ),
                              ],
                              onSubmitted: (_) {
                                _amountFocusNode.unfocus();
                                _evaluateAmountExpression(animate: true);
                              },
                              decoration: InputDecoration(
                                hintText: '0.00',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                filled: false,
                                fillColor: Colors.transparent,
                                contentPadding: EdgeInsets.zero,
                                isDense: true,
                                hintStyle: TextStyle(fontSize: 15, color: itemHintColor),
                              ),
                              style: TextStyle(
                                fontSize: 15,
                                color: _isMorphingAmount ? Colors.transparent : itemTextColor,
                              ),
                            ),
                            if (_isMorphingAmount)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: _buildAmountMorphOverlay(
                                    itemTextColor: itemTextColor,
                                    accentColor: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Paid by & Split Section
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Paid by',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: itemTextColor),
                        ),
                        const SizedBox(height: 6),
                        CustomDropdownField<String>(
                          value: _paidBy,
                          items: widget.group.members,
                          itemLabel: (m) => m,
                          onChanged: (val) {
                            setState(() => _paidBy = val);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Split',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: itemTextColor),
                        ),
                        const SizedBox(height: 6),
                        CustomDropdownField<bool>(
                          value: _isEqually,
                          items: const [true, false],
                          itemLabel: (isEq) => isEq ? 'Equally' : 'Exactly',
                          onChanged: (val) {
                            setState(() {
                              _isEqually = val;
                              if (_isEqually) {
                                _selectedMembers = List.from(widget.group.members);
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              
              Divider(color: theme.dividerColor),
              const SizedBox(height: 12),

              // Split with section
              SizedBox(
                height: 32,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Split with:',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: itemTextColor),
                      ),
                    ),
                    Visibility(
                      visible: !_isEqually,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: !_isEqually
                              ? () {
                                  FeedbackService.selectionClick();
                                  setState(() {
                                    if (_selectedMembers.length == widget.group.members.length) {
                                      _selectedMembers.clear();
                                    } else {
                                      _selectedMembers = List.from(widget.group.members);
                                    }
                                  });
                                }
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: (_selectedMembers.length == widget.group.members.length ||
                                            (_selectedMembers.isNotEmpty &&
                                                _selectedMembers.length < widget.group.members.length))
                                        ? AppTheme.brandColor
                                        : theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: AppTheme.brandColor,
                                      width: 1.5,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: _selectedMembers.length == widget.group.members.length
                                      ? const Icon(Icons.check, size: 13, color: Colors.white)
                                      : (_selectedMembers.isNotEmpty
                                          ? const Icon(Icons.remove, size: 13, color: Colors.white)
                                          : null),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Select all',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.brandColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: widget.group.members.map((m) {
                      final isSelected = _isEqually || _selectedMembers.contains(m);
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: _isEqually
                                ? null
                                : () {
                                    FeedbackService.selectionClick();
                                    setState(() {
                                      if (_selectedMembers.contains(m)) {
                                        _selectedMembers.remove(m);
                                      } else {
                                        _selectedMembers.add(m);
                                      }
                                    });
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: _isEqually
                                    ? theme.dividerColor.withValues(alpha: 0.5)
                                    : (isSelected ? theme.colorScheme.onSurface : theme.cardColor),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _isEqually
                                      ? theme.dividerColor
                                      : (isSelected ? theme.colorScheme.onSurface : theme.dividerColor),
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                m.replaceAll(' (You)', ''), // Cleanup name for chips
                                style: TextStyle(
                                  color: _isEqually
                                      ? itemTextColor
                                      : (isSelected ? (theme.brightness == Brightness.dark ? Colors.black : Colors.white) : itemTextColor.withValues(alpha: 0.7)),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              
                      ],
                    ),
                  ),
                ),
              ),

              // Sticky Action Footer
              Divider(height: 1, thickness: 1, color: theme.dividerColor),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: OutlinedButton(
                        onPressed: () {
                          FeedbackService.lightImpact();
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(96, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                          side: BorderSide(color: theme.dividerColor, width: 1.5),
                          shape: const StadiumBorder(),
                          backgroundColor: theme.cardColor,
                          elevation: 0,
                        ),
                        child: Text(
                          'Cancel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: itemTextColor,
                            fontWeight: FontWeight.w500,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: ElevatedButton(
                        onPressed: _saveExpense,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(124, 44),
                          backgroundColor: AppTheme.brandColor, // Purple brand theme
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                          shape: const StadiumBorder(),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Save Expense',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmountMorphOverlay({
    required Color itemTextColor,
    required Color accentColor,
  }) {
    return AnimatedBuilder(
      animation: _amountMorphController,
      builder: (context, _) {
        final t = _amountMorphController.value;

        // Outgoing typed expression compresses and dissolves into soft focus.
        final outProgress = Curves.easeInCubic.transform((t / 0.55).clamp(0.0, 1.0));
        final outOpacity = (1.0 - outProgress).clamp(0.0, 1.0);
        final outScale = 1.0 - 0.14 * outProgress;
        final outSlideY = -4.0 * outProgress;
        final outBlur = 4.0 * outProgress;

        // Incoming calculated result crystallizes with a subtle spring settle and accent flash.
        final inRaw = ((t - 0.25) / 0.75).clamp(0.0, 1.0);
        final inFade = Curves.easeOutCubic.transform(inRaw);
        final inScale = TweenSequence<double>([
          TweenSequenceItem(
            tween: Tween(begin: 0.82, end: 1.06).chain(CurveTween(curve: Curves.easeOutCubic)),
            weight: 65,
          ),
          TweenSequenceItem(
            tween: Tween(begin: 1.06, end: 1.0).chain(CurveTween(curve: Curves.easeInOutCubic)),
            weight: 35,
          ),
        ]).transform(inRaw);
        final inSlideY = 5.0 * (1.0 - inFade);
        final inBlur = 4.5 * (1.0 - inFade);
        final colorBlend = Curves.easeOut.transform(inRaw);
        final inColor = Color.lerp(accentColor, itemTextColor, colorBlend) ?? itemTextColor;

        Widget buildBlurredText(Widget child, double blur) {
          if (blur <= 0.05) return child;
          return ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: child,
          );
        }

        return ClipRect(
          clipBehavior: Clip.none,
          child: SizedBox.expand(
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                if (outOpacity > 0.01)
                  Transform.translate(
                    offset: Offset(0, outSlideY),
                    child: Transform.scale(
                      scale: outScale,
                      alignment: Alignment.centerLeft,
                      child: Opacity(
                        opacity: outOpacity,
                        child: buildBlurredText(
                          Text(
                            _morphFromText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, color: itemTextColor),
                          ),
                          outBlur,
                        ),
                      ),
                    ),
                  ),
                if (inFade > 0.01)
                  Transform.translate(
                    offset: Offset(0, inSlideY),
                    child: Transform.scale(
                      scale: inScale,
                      alignment: Alignment.centerLeft,
                      child: Opacity(
                        opacity: inFade,
                        child: buildBlurredText(
                          Text(
                            _morphToText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: inColor,
                            ),
                          ),
                          inBlur,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
