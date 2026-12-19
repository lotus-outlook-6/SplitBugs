import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';

class SettleUpDialog extends StatefulWidget {
  final GroupModel group;
  final List<Debt> allDebts;

  const SettleUpDialog({Key? key, required this.group, required this.allDebts}) : super(key: key);

  @override
  State<SettleUpDialog> createState() => _SettleUpDialogState();
}

enum DialogStep { selection, amount, success }

class _SettleUpDialogState extends State<SettleUpDialog> {
  final Set<Debt> _selectedDebts = {};
  DialogStep _currentStep = DialogStep.selection;
  double _totalRecordedAmount = 0.0;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  Debt? _singleSelectedDebt;

  String get _currencySymbol {
    final currency = widget.group.currency;
    if (currency.contains('AUD') || currency.contains('A\$')) return 'A\$';
    if (currency.contains('CAD') || currency.contains('C\$')) return 'C\$';
    final matchInParen = RegExp(r'\((.*?)\)').firstMatch(currency);
    if (matchInParen != null) {
      return matchInParen.group(1)!;
    }
    final match = RegExp(r'[\u20B9$€£¥]').firstMatch(currency);
    if (match != null) {
      return match.group(0)!;
    }
    final cleaned = currency.replaceAll(RegExp(r'[\(\)]'), '').trim();
    return cleaned.isNotEmpty ? cleaned : '₹';
  }

  Widget _buildMemberAvatar(String member, {required bool isSelected}) {
    final myName = StorageService.getString('user_name');
    final isMe = member.contains('(You)') ||
        (myName != null &&
            myName.trim().isNotEmpty &&
            member.trim().toLowerCase() == myName.trim().toLowerCase());

    if (isMe) {
      return UserAvatar(
        radius: 17,
        name: myName ?? member.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim(),
        base64Image: StorageService.getString('user_pfp_base64'),
        themeColorHex: StorageService.getString('user_pfp_color'),
      );
    }

    final clean = member.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
    final color = ColorUtils.getColorForString(clean);
    return CircleAvatar(
      radius: 17,
      backgroundColor: color.withValues(alpha: 0.16),
      child: Text(
        clean.isNotEmpty ? clean[0].toUpperCase() : '?',
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  String _findPaymentReason(String from, String to) {
    for (final exp in widget.group.expenses.reversed) {
      if (exp.paidBy == to && exp.splitWith.contains(from) && exp.description.toLowerCase() != 'payment') {
        if (exp.categoryItem != null) {
          return exp.categoryItem!.name;
        }
        return exp.description;
      }
    }
    return 'Payment';
  }

  ExpenseItem? _findPaymentCategory(String from, String to) {
    for (final exp in widget.group.expenses.reversed) {
      if (exp.paidBy == to && exp.splitWith.contains(from) && exp.description.toLowerCase() != 'payment') {
        if (exp.categoryItem != null) {
          return exp.categoryItem;
        }
        final item = ExpenseCategory.findItemByName(exp.description);
        if (item != null) return item;
      }
    }
    return null;
  }

  void _toggleAll() {
    FeedbackService.selectionClick();
    setState(() {
      if (_selectedDebts.length == widget.allDebts.length) {
        _selectedDebts.clear();
      } else {
        _selectedDebts.addAll(widget.allDebts);
      }
      _updateSingleSelection();
    });
  }

  void _toggleDebt(Debt debt) {
    FeedbackService.selectionClick();
    setState(() {
      if (_selectedDebts.contains(debt)) {
        _selectedDebts.remove(debt);
      } else {
        _selectedDebts.add(debt);
      }
      _updateSingleSelection();
    });
  }

  void _updateSingleSelection() {
    if (_selectedDebts.length == 1) {
      _singleSelectedDebt = _selectedDebts.first;
      _amountController.text = _singleSelectedDebt!.amount.toStringAsFixed(2);
      final reason = _findPaymentReason(_singleSelectedDebt!.from, _singleSelectedDebt!.to);
      _reasonController.text = reason != 'Payment' ? reason : '';
    } else {
      _singleSelectedDebt = null;
      _reasonController.clear();
    }
  }

  void _recordPayment() async {
    if (_selectedDebts.isEmpty) return;
    
    final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
    final activityProvider = Provider.of<ActivityProvider>(context, listen: false);

    double totalAmount = 0.0;

    if (_singleSelectedDebt != null && _currentStep == DialogStep.amount) {
      final customAmountStr = _amountController.text;
      final customAmount = double.tryParse(customAmountStr) ?? _singleSelectedDebt!.amount;
      totalAmount = customAmount;
      
      final entered = _reasonController.text.trim();
      final reason = entered.isNotEmpty 
          ? entered 
          : _findPaymentReason(_singleSelectedDebt!.from, _singleSelectedDebt!.to);
      final catItem = ExpenseCategory.findItemByName(reason) ?? 
          _findPaymentCategory(_singleSelectedDebt!.from, _singleSelectedDebt!.to);

      final expense = ExpenseModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        description: reason,
        amount: customAmount,
        currency: widget.group.currency,
        paidBy: _singleSelectedDebt!.from,
        splitWith: [_singleSelectedDebt!.to],
        splits: {_singleSelectedDebt!.to: customAmount},
        categoryItem: catItem,
        date: DateTime.now(),
        isPayment: true,
      );
      groupsProvider.addExpense(widget.group.id, expense, activityProvider, isPayment: true);
    } else {
      for (final debt in _selectedDebts) {
        totalAmount += debt.amount;
        final reason = _findPaymentReason(debt.from, debt.to);
        final catItem = ExpenseCategory.findItemByName(reason) ?? 
            _findPaymentCategory(debt.from, debt.to);
        final expense = ExpenseModel(
          id: DateTime.now().millisecondsSinceEpoch.toString() + _selectedDebts.toList().indexOf(debt).toString(),
          description: reason,
          amount: debt.amount,
          currency: widget.group.currency,
          paidBy: debt.from,
          splitWith: [debt.to],
          splits: {debt.to: debt.amount},
          categoryItem: catItem,
          date: DateTime.now(),
          isPayment: true,
        );
        groupsProvider.addExpense(widget.group.id, expense, activityProvider, isPayment: true);
      }
    }
    
    setState(() {
      _totalRecordedAmount = totalAmount;
      _currentStep = DialogStep.success;
    });

    FeedbackService.playSettledUp();

    await Future.delayed(const Duration(seconds: 5));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final topInset = math.max(12.0, mediaQuery.viewPadding.top + 8.0);
    final availableHeight =
        (mediaQuery.size.height - mediaQuery.viewInsets.bottom - topInset - 16.0)
            .clamp(240.0, 620.0);

    Widget currentWidget;
    switch (_currentStep) {
      case DialogStep.selection:
        currentWidget = _buildSelectionState(context);
        break;
      case DialogStep.amount:
        currentWidget = _buildAmountState(context);
        break;
      case DialogStep.success:
        currentWidget = _buildSuccessState(context);
        break;
    }

    return Dialog(
      backgroundColor: theme.cardColor,
      insetPadding: EdgeInsets.fromLTRB(16, topInset, 16, 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: theme.dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              reverseDuration: const Duration(milliseconds: 140),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
                return Stack(
                  alignment: Alignment.topCenter,
                  children: <Widget>[
                    ...previousChildren.map((w) => Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: w,
                        )),
                    if (currentChild != null) currentChild,
                  ],
                );
              },
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.0, 0.04),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: currentWidget,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String subtitle) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.brandColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.payments_rounded,
                  color: AppTheme.brandColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Settle Up',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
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
      ],
    );
  }

  Widget _buildFooter({
    required BuildContext context,
    required String cancelLabel,
    required VoidCallback onCancel,
    required String confirmLabel,
    required VoidCallback? onConfirm,
  }) {
    final theme = Theme.of(context);
    final itemTextColor = theme.brightness == Brightness.dark ? Colors.white : Colors.black;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(height: 1, thickness: 1, color: theme.dividerColor),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    FeedbackService.lightImpact();
                    onCancel();
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    side: BorderSide(color: theme.dividerColor, width: 1.5),
                    shape: const StadiumBorder(),
                    backgroundColor: theme.cardColor,
                    elevation: 0,
                  ),
                  child: Text(
                    cancelLabel,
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
              Expanded(
                child: ElevatedButton(
                  onPressed: onConfirm,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: AppTheme.brandColor,
                    disabledBackgroundColor: theme.dividerColor.withValues(alpha: 0.4),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: theme.disabledColor,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: Text(
                    confirmLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessState(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('success'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 48.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: AnimatedCheckmark(),
          ),
          const SizedBox(height: 24),
          Text(
            'Payment of ${CurrencyFormatter.format(_totalRecordedAmount, symbol: _currencySymbol)} recorded!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountState(BuildContext context) {
    final theme = Theme.of(context);
    final debt = _singleSelectedDebt;
    String cleanName(String name) => name.contains('(You)') ? 'You' : name.trim();

    return Column(
      key: const ValueKey('amount'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context, 'Confirm amount & optional note'),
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
                  if (debt != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.brandColor.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.brandColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          _buildMemberAvatar(debt.from, isSelected: true),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${cleanName(debt.from)} pays ${cleanName(debt.to)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(debt.amount, symbol: _currencySymbol),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.brandColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    'Amount paid',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border.all(color: theme.dividerColor),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          alignment: Alignment.center,
                          child: Text(
                            _currencySymbol,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Container(width: 1, height: 46, color: theme.dividerColor),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: TextField(
                              controller: _amountController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                                isDense: true,
                              ),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Payment note (optional)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border.all(color: theme.dividerColor),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: TextField(
                      controller: _reasonController,
                      decoration: InputDecoration(
                        hintText: 'e.g., Train, Bus, Dinner',
                        hintStyle: TextStyle(
                          color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.65) ??
                              Colors.grey.shade400,
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        isDense: true,
                      ),
                      style: TextStyle(
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        _buildFooter(
          context: context,
          cancelLabel: 'Back',
          onCancel: () => setState(() => _currentStep = DialogStep.selection),
          confirmLabel: 'Record Payment',
          onConfirm: _recordPayment,
        ),
      ],
    );
  }

  Widget _buildSelectionState(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;

    return Column(
      key: const ValueKey('selection'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context, 'Record a cash or online payment'),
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
                  if (widget.allDebts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'All settled up!',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: secondaryTextColor),
                      ),
                    )
                  else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Select debt to settle',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondaryTextColor,
                          ),
                        ),
                        if (widget.allDebts.length > 1)
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: _toggleAll,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      color: _selectedDebts.length == widget.allDebts.length
                                          ? AppTheme.brandColor
                                          : theme.colorScheme.surface,
                                      borderRadius: BorderRadius.circular(5),
                                      border: _selectedDebts.length == widget.allDebts.length
                                          ? null
                                          : Border.all(color: theme.dividerColor, width: 1.5),
                                    ),
                                    child: _selectedDebts.length == widget.allDebts.length
                                        ? const Icon(Icons.check, color: Colors.white, size: 13)
                                        : null,
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    'Select all',
                                    style: TextStyle(
                                      color: _selectedDebts.length == widget.allDebts.length
                                          ? AppTheme.brandColor
                                          : secondaryTextColor,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...widget.allDebts.map((debt) {
                      final isSelected = _selectedDebts.contains(debt);

                      String cleanName(String name) => name.contains('(You)') ? 'You' : name.trim();
                      final fromName = cleanName(debt.from);
                      final toName = cleanName(debt.to);

                      return MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _toggleDebt(debt),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.brandColor.withValues(alpha: 0.08)
                                  : theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected ? AppTheme.brandColor : theme.dividerColor,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                _buildMemberAvatar(debt.from, isSelected: isSelected),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$fromName pays $toName',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        CurrencyFormatter.format(debt.amount, symbol: _currencySymbol),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(Icons.check_circle, color: AppTheme.brandColor, size: 22)
                                else
                                  Icon(Icons.circle_outlined, color: theme.dividerColor, size: 22),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        ),
        _buildFooter(
          context: context,
          cancelLabel: 'Cancel',
          onCancel: () => Navigator.pop(context),
          confirmLabel: _selectedDebts.length > 1 ? 'Record Payments' : 'Next',
          onConfirm: _selectedDebts.isEmpty
              ? null
              : () {
                  if (_selectedDebts.length == 1) {
                    FeedbackService.lightImpact();
                    setState(() {
                      _currentStep = DialogStep.amount;
                    });
                  } else {
                    _recordPayment();
                  }
                },
        ),
      ],
    );
  }
}

class AnimatedCheckmark extends StatefulWidget {
  const AnimatedCheckmark({super.key});

  @override
  State<AnimatedCheckmark> createState() => _AnimatedCheckmarkState();
}

class _AnimatedCheckmarkState extends State<AnimatedCheckmark> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _checkAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.elasticOut),
    ));
    _checkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.3, 0.8, curve: Curves.easeOutCubic),
    ));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        width: 88,
        height: 88,
        decoration: const BoxDecoration(
          color: Color(0xFF10B981),
          shape: BoxShape.circle,
        ),
        child: CustomPaint(
          painter: CheckmarkPainter(progress: _checkAnimation),
        ),
      ),
    );
  }
}

class CheckmarkPainter extends CustomPainter {
  final Animation<double> progress;

  CheckmarkPainter({required this.progress}) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value == 0) return;

    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    path.moveTo(size.width * 0.28, size.height * 0.53);
    path.lineTo(size.width * 0.45, size.height * 0.7);
    path.lineTo(size.width * 0.72, size.height * 0.35);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    
    final metric = metrics.first;
    final extractPath = metric.extractPath(0.0, metric.length * progress.value);
    
    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(covariant CheckmarkPainter oldDelegate) {
    return oldDelegate.progress.value != progress.value;
  }
}
