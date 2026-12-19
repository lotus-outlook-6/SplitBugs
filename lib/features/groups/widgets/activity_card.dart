import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/widgets/category_icon_widget.dart';
import 'package:intl/intl.dart';

class ActivityCard extends StatefulWidget {
  final GroupModel group;
  final ScrollController? parentScrollController;

  final String? initialExpandedExpenseId;

  const ActivityCard({
    Key? key, 
    required this.group,
    this.parentScrollController,
    this.initialExpandedExpenseId,
  }) : super(key: key);

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard> {
  final Set<String> _expandedExpenseIds = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialExpandedExpenseId != null) {
      _expandedExpenseIds.add(widget.initialExpandedExpenseId!);
    }
  }

  @override
  void didUpdateWidget(ActivityCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialExpandedExpenseId != null &&
        widget.initialExpandedExpenseId != oldWidget.initialExpandedExpenseId) {
      _expandedExpenseIds.add(widget.initialExpandedExpenseId!);
    }
  }

  void _confirmDelete(BuildContext context, ExpenseModel expense) {
    FeedbackService.heavyImpact();
    final isPayment = expense.description == 'Payment';
    final title = isPayment ? 'Delete Payment?' : 'Delete Expense?';
    final msg = isPayment 
        ? 'Are you sure you want to delete this payment? This will update balances for everyone involved.'
        : 'Are you sure you want to delete this expense? This will update balances for everyone involved.';

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                msg,
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        FeedbackService.lightImpact();
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: Theme.of(context).dividerColor),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        FeedbackService.heavyImpact();
                        final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
                        final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
                        groupsProvider.deleteExpense(widget.group.id, expense.id, activityProvider);
                        Navigator.pop(context);
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Expense deleted'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: Colors.black87,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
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

  String _cleanCurrencySymbol(String currency) {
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

  void _confirmBatchDelete(BuildContext context, List<ExpenseModel> payments) {
    FeedbackService.heavyImpact();
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                payments.length > 1 ? 'Delete Payments?' : 'Delete Payment?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                payments.length > 1 
                    ? 'Are you sure you want to delete all ${payments.length} payments? This will update balances for everyone involved.'
                    : 'Are you sure you want to delete this payment? This will update balances for everyone involved.',
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        FeedbackService.lightImpact();
                        Navigator.pop(context);
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        FeedbackService.heavyImpact();
                        Navigator.pop(context);
                        final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
                        final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
                        for (final payment in payments) {
                          groupsProvider.deleteExpense(widget.group.id, payment.id, activityProvider);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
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

  @override
  Widget build(BuildContext context) {
    final expenses = List<ExpenseModel>.from(widget.group.expenses)
      ..sort((a, b) => b.date.compareTo(a.date));

    final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
    bool isPaymentRecord(ExpenseModel exp) {
      if (exp.isPayment) return true;
      final desc = exp.description.trim().toLowerCase();
      if (desc == 'payment' || desc.startsWith('payment')) return true;
      if (activityProvider.activities.any((a) => a.expenseId == exp.id && a.type == 'payment_settled')) {
        return true;
      }
      if (activityProvider.activities.any((a) =>
          a.type == 'payment_settled' &&
          a.groupId == widget.group.id &&
          a.text.contains(exp.paidBy) &&
          a.text.contains(exp.amount.toStringAsFixed(2)))) {
        return true;
      }
      return false;
    }

    final List<dynamic> displayItems = [];
    List<ExpenseModel> currentPaymentGroup = [];

    for (final expense in expenses) {
      if (isPaymentRecord(expense)) {
        currentPaymentGroup.add(expense);
      } else {
        if (currentPaymentGroup.isNotEmpty) {
          displayItems.add(currentPaymentGroup);
          currentPaymentGroup = [];
        }
        displayItems.add(expense);
      }
    }
    if (currentPaymentGroup.isNotEmpty) {
      displayItems.add(currentPaymentGroup);
    }

    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Activity',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (expenses.isNotEmpty)
                  Text(
                    DateFormat('MMMM yyyy').format(expenses.first.date).toUpperCase(),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                      letterSpacing: 0.6,
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: theme.dividerColor),
          if (expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  'No expenses yet. Add one above!',
                  style: TextStyle(color: theme.textTheme.bodySmall?.color ?? const Color(0xFF9CA3AF), fontSize: 15),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: displayItems.length,
              separatorBuilder: (context, index) => Divider(
                height: 1,
                thickness: 1,
                color: theme.dividerColor,
              ),
              itemBuilder: (context, index) {
                final item = displayItems[index];
                if (item is List<ExpenseModel>) {
                  final isTarget = widget.initialExpandedExpenseId != null &&
                      item.any((p) => p.id == widget.initialExpandedExpenseId);
                  return _GroupedPaymentsTileItem(
                    key: ValueKey('payment_group_${item.first.id}'),
                    payments: item,
                    group: widget.group,
                    currencySymbol: _cleanCurrencySymbol(widget.group.currency),
                    onDelete: _confirmDelete,
                    onBatchDelete: _confirmBatchDelete,
                    parentScrollController: widget.parentScrollController,
                    initiallyExpanded: isTarget,
                  );
                } else {
                  final expense = item as ExpenseModel;
                  final isTarget = widget.initialExpandedExpenseId == expense.id;
                  return _ExpenseTileItem(
                    key: ValueKey(expense.id),
                    expense: expense,
                    group: widget.group,
                    currencySymbol: _cleanCurrencySymbol(expense.currency),
                    onDelete: _confirmDelete,
                    parentScrollController: widget.parentScrollController,
                    initiallyExpanded: isTarget,
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}

class _ExpenseTileItem extends StatefulWidget {
  final ExpenseModel expense;
  final GroupModel group;
  final String currencySymbol;
  final void Function(BuildContext, ExpenseModel) onDelete;
  final ScrollController? parentScrollController;
  final bool initiallyExpanded;

  const _ExpenseTileItem({
    Key? key,
    required this.expense,
    required this.group,
    required this.currencySymbol,
    required this.onDelete,
    this.parentScrollController,
    this.initiallyExpanded = false,
  }) : super(key: key);

  @override
  State<_ExpenseTileItem> createState() => _ExpenseTileItemState();
}

class _ExpenseTileItemState extends State<_ExpenseTileItem>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _expandAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _rotationAnimation;
  late final AnimationController _highlightController;
  late final Animation<double> _highlightAnimation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
    );

    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOutCubic,
      ),
    );

    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    _highlightAnimation = CurvedAnimation(
      parent: _highlightController,
      curve: Curves.easeOut,
    );

    if (widget.initiallyExpanded) {
      _isExpanded = true;
      _controller.value = 1.0;
      _highlightController.value = 1.0;
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          _highlightController.reverse();
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) {
            Scrollable.ensureVisible(
              context,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              alignment: 0.3,
            );
          }
        });
      });
    }
  }

  @override
  void didUpdateWidget(_ExpenseTileItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initiallyExpanded && !oldWidget.initiallyExpanded) {
      if (!_isExpanded) {
        setState(() {
          _isExpanded = true;
          _controller.value = 1.0;
        });
      }
      _highlightController.value = 1.0;
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          _highlightController.reverse();
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) {
            Scrollable.ensureVisible(
              context,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              alignment: 0.3,
            );
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _highlightController.dispose();
    super.dispose();
  }

  bool get _isPayment {
    final expense = widget.expense;
    if (expense.isPayment) return true;
    final desc = expense.description.trim().toLowerCase();
    if (desc == 'payment' || desc.startsWith('payment')) return true;
    try {
      final actProvider = Provider.of<ActivityProvider>(context, listen: false);
      if (actProvider.activities.any((a) => a.expenseId == expense.id && a.type == 'payment_settled')) {
        return true;
      }
      if (actProvider.activities.any((a) =>
          a.type == 'payment_settled' &&
          a.groupId == widget.group.id &&
          a.text.contains(expense.paidBy) &&
          a.text.contains(expense.amount.toStringAsFixed(2)))) {
        return true;
      }
    } catch (_) {}
    return false;
  }

  void _scrollToEnsureVisible() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || widget.parentScrollController?.hasClients != true) return;

    final position = renderBox.localToGlobal(Offset.zero).dy;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Estimate the expanded height
    final estimatedExpandedHeight = 160.0 + (widget.expense.splits.length * 35.0);
    final bottomPosition = position + estimatedExpandedHeight;
    final minSafeTop = 130.0; // Header height + padding
    
    if (position < minSafeTop) {
      // It's hidden under the top header, scroll UP to reveal it
      final scrollAmount = position - minSafeTop;
      widget.parentScrollController!.animateTo(
        widget.parentScrollController!.position.pixels + scrollAmount,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else if (bottomPosition > screenHeight - 20) {
      // It overflows the bottom, scroll DOWN to reveal it
      double scrollAmount = bottomPosition - (screenHeight - 20);
      // Don't push the top under the header if the card is huge
      if (position - scrollAmount < minSafeTop) {
        scrollAmount = position - minSafeTop;
      }
      if (scrollAmount > 0) {
        widget.parentScrollController!.animateTo(
          widget.parentScrollController!.position.pixels + scrollAmount,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  void _toggleExpand() {
    FeedbackService.selectionClick();
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _controller.forward();
        _scrollToEnsureVisible();
      } else {
        _controller.reverse();
      }
    });
  }

  String _memberDisplayName(
    String member,
    String currentUserName, {
    required bool firstNameOnly,
  }) {
    final isMe = member.contains('(You)') ||
        member.toLowerCase() == currentUserName.toLowerCase() ||
        member.toLowerCase() == '$currentUserName (you)'.toLowerCase();
    if (isMe) return 'You';
    final clean = member.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
    if (!firstNameOnly) return clean;
    return clean.isNotEmpty ? clean.split(RegExp(r'\s+')).first : clean;
  }

  Widget _buildSplitMemberAvatar(String member, String currentUserName) {
    final isMe = member.contains('(You)') ||
        member.toLowerCase() == currentUserName.toLowerCase() ||
        member.toLowerCase() == '$currentUserName (you)'.toLowerCase();
    if (isMe) {
      return UserAvatar(
        radius: 13,
        name: currentUserName,
        base64Image: StorageService.getString('user_pfp_base64'),
        themeColorHex: StorageService.getString('user_pfp_color'),
      );
    }
    final clean = member.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
    final color = ColorUtils.getColorForString(clean);
    return CircleAvatar(
      radius: 13,
      backgroundColor: color.withValues(alpha: 0.18),
      child: Text(
        clean.isNotEmpty ? clean[0].toUpperCase() : '?',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expense = widget.expense;
    final currencySymbol = widget.currencySymbol;
    final currentUserName = StorageService.getString('user_name') ?? 'Me';
    final payerName = _memberDisplayName(
      expense.paidBy,
      currentUserName,
      firstNameOnly: !_isExpanded,
    );

    final splitMembersStr = expense.splitWith.length == widget.group.members.length
        ? 'Split for all'
        : expense.splitWith.length <= 2
            ? expense.splitWith
                .map((s) => _memberDisplayName(s, currentUserName, firstNameOnly: true))
                .join(', ')
            : '${expense.splitWith.take(2).map((s) => _memberDisplayName(s, currentUserName, firstNameOnly: true)).join(', ')} + ${expense.splitWith.length - 2}';

    return AnimatedBuilder(
      animation: _highlightAnimation,
      builder: (context, child) {
        final highlightVal = _highlightAnimation.value;
        final groupColor = widget.group.avatarColor;
        return Stack(
          children: [
            if (highlightVal > 0.005)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: groupColor.withValues(alpha: 0.12 * highlightVal),
                  ),
                ),
              ),
            child!,
            if (highlightVal > 0.005)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: groupColor.withValues(alpha: 0.9 * highlightVal),
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(2),
                        bottomRight: Radius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: Column(
      children: [
        InkWell(
          onTap: _toggleExpand,
          hoverColor: Colors.black.withValues(alpha: 0.015),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date Column (matching Image 2/3: SEPT 10px, day 18px)
                SizedBox(
                  width: 36,
                  height: 40,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        expense.date.month == 9
                            ? 'SEPT'
                            : DateFormat('MMM').format(expense.date).toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        expense.date.day.toString(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Category Icon Box (38x38, radius 8) - Shows green tick if this is a payment!
                CategoryIconWidget(
                  item: expense.categoryItem,
                  isPayment: _isPayment,
                  size: 20,
                  containerSize: 38,
                  borderRadius: 8,
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                const SizedBox(width: 10),
                // Middle: Description & Paid Info
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              expense.description,
                              maxLines: _isExpanded ? null : 1,
                              overflow: _isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF4B5563),
                                  fontFamily: 'Inter',
                                ),
                                children: [
                                  TextSpan(
                                    text: payerName,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF374151),
                                    ),
                                  ),
                                  const TextSpan(text: ' paid '),
                                  TextSpan(
                                    text: CurrencyFormatter.format(expense.amount, symbol: currencySymbol),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF374151),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Right: Split Info & Rotating Chevron
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 85,
                            ),
                            child: Text(
                              splitMembersStr,
                              textAlign: TextAlign.right,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          RotationTransition(
                            turns: _rotationAnimation,
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Smooth Accordion Expand-Down Transition
        SizeTransition(
          axisAlignment: -1.0, // Anchored to top, expands smoothly downwards!
          sizeFactor: _expandAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20).copyWith(bottom: 16),
              child: Column(
                children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 12),
                      child: Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor),
                    ),
                    ...expense.splits.entries.map((split) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  _buildSplitMemberAvatar(
                                    split.key,
                                    currentUserName,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      split.key,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF374151),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              CurrencyFormatter.format(split.value, symbol: currencySymbol),
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 6),
                      child: Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _DeleteExpenseButton(
                        onTap: () => widget.onDelete(context, expense),
                        label: _isPayment ? 'Delete Payment' : 'Delete Expense',
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ),
      ],
    ),
  );
}
}

class _DeleteExpenseButton extends StatefulWidget {
  final VoidCallback onTap;
  final String label;
  const _DeleteExpenseButton({required this.onTap, this.label = 'Delete Expense'});

  @override
  State<_DeleteExpenseButton> createState() => _DeleteExpenseButtonState();
}

class _DeleteExpenseButtonState extends State<_DeleteExpenseButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final restBg = const Color(0xFFEF4444).withValues(alpha: isDark ? 0.08 : 0.06);
    final restBorderColor = const Color(0xFFEF4444).withValues(alpha: isDark ? 0.28 : 0.25);
    final hoverBg = isDark
        ? const Color(0xFFEF4444).withValues(alpha: 0.18)
        : const Color(0xFFFEE2E2);
    final hoverBorderColor = const Color(0xFFEF4444).withValues(alpha: isDark ? 0.6 : 0.55);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: _isHovered ? hoverBg : restBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _isHovered ? hoverBorderColor : restBorderColor,
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(8),
            hoverColor: Colors.transparent,
            highlightColor: hoverBg,
            splashColor: const Color(0xFFEF4444).withValues(alpha: 0.22),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFEF4444),
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupedPaymentsTileItem extends StatefulWidget {
  final List<ExpenseModel> payments;
  final GroupModel group;
  final String currencySymbol;
  final void Function(BuildContext, ExpenseModel) onDelete;
  final void Function(BuildContext, List<ExpenseModel>) onBatchDelete;
  final ScrollController? parentScrollController;
  final bool initiallyExpanded;

  const _GroupedPaymentsTileItem({
    Key? key,
    required this.payments,
    required this.group,
    required this.currencySymbol,
    required this.onDelete,
    required this.onBatchDelete,
    this.parentScrollController,
    this.initiallyExpanded = false,
  }) : super(key: key);

  @override
  State<_GroupedPaymentsTileItem> createState() => _GroupedPaymentsTileItemState();
}

class _GroupedPaymentsTileItemState extends State<_GroupedPaymentsTileItem>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _expandAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _rotationAnimation;
  late final AnimationController _highlightController;
  late final Animation<double> _highlightAnimation;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
    );
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOutCubic,
      ),
    );

    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    _highlightAnimation = CurvedAnimation(
      parent: _highlightController,
      curve: Curves.easeOut,
    );

    if (widget.initiallyExpanded) {
      _isExpanded = true;
      _controller.value = 1.0;
      _highlightController.value = 1.0;
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          _highlightController.reverse();
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) {
            Scrollable.ensureVisible(
              context,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              alignment: 0.3,
            );
          }
        });
      });
    }
  }

  @override
  void didUpdateWidget(_GroupedPaymentsTileItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initiallyExpanded && !oldWidget.initiallyExpanded) {
      if (!_isExpanded) {
        setState(() {
          _isExpanded = true;
          _controller.value = 1.0;
        });
      }
      _highlightController.value = 1.0;
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          _highlightController.reverse();
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) {
            Scrollable.ensureVisible(
              context,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              alignment: 0.3,
            );
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _highlightController.dispose();
    super.dispose();
  }

  void _scrollToEnsureVisible() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || widget.parentScrollController?.hasClients != true) return;

    final position = renderBox.localToGlobal(Offset.zero).dy;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Estimate the expanded height
    final estimatedExpandedHeight = 120.0 + (widget.payments.length * 50.0);
    final bottomPosition = position + estimatedExpandedHeight;
    final minSafeTop = 130.0; // Header height + padding
    
    if (position < minSafeTop) {
      // It's hidden under the top header, scroll UP to reveal it
      final scrollAmount = position - minSafeTop;
      widget.parentScrollController!.animateTo(
        widget.parentScrollController!.position.pixels + scrollAmount,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else if (bottomPosition > screenHeight - 20) {
      // It overflows the bottom, scroll DOWN to reveal it
      double scrollAmount = bottomPosition - (screenHeight - 20);
      // Don't push the top under the header if the card is huge
      if (position - scrollAmount < minSafeTop) {
        scrollAmount = position - minSafeTop;
      }
      if (scrollAmount > 0) {
        widget.parentScrollController!.animateTo(
          widget.parentScrollController!.position.pixels + scrollAmount,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  void _toggleExpand() {
    FeedbackService.selectionClick();
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _controller.forward();
        _scrollToEnsureVisible();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // The date of the most recent payment
    final latestDate = widget.payments.first.date;
    final totalAmount = widget.payments.fold(0.0, (sum, p) => sum + p.amount);
    final paymentCount = widget.payments.length;

    return AnimatedBuilder(
      animation: _highlightAnimation,
      builder: (context, child) {
        final highlightVal = _highlightAnimation.value;
        final groupColor = widget.group.avatarColor;
        return Stack(
          children: [
            if (highlightVal > 0.005)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: groupColor.withValues(alpha: 0.12 * highlightVal),
                  ),
                ),
              ),
            child!,
            if (highlightVal > 0.005)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: groupColor.withValues(alpha: 0.9 * highlightVal),
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(2),
                        bottomRight: Radius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: Column(
      children: [
        InkWell(
          onTap: _toggleExpand,
          hoverColor: Colors.black.withValues(alpha: 0.015),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 36,
                  height: 40,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        latestDate.month == 9
                            ? 'SEPT'
                            : DateFormat('MMM').format(latestDate).toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        latestDate.day.toString(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: const Center(
                    child: Icon(Icons.check_circle, color: Color(0xFF10B981), size: 20),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              paymentCount > 1 ? 'Payments Settled' : 'Payment Settled',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF4B5563),
                                  fontFamily: 'Inter',
                                ),
                                children: [
                                  TextSpan(
                                    text: paymentCount > 1 
                                        ? '$paymentCount payments totaling '
                                        : 'Totaling ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF374151),
                                    ),
                                  ),
                                  TextSpan(
                                    text: CurrencyFormatter.format(totalAmount, symbol: widget.currencySymbol),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 20),
                          RotationTransition(
                            turns: _rotationAnimation,
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizeTransition(
          axisAlignment: -1.0,
          sizeFactor: _expandAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20).copyWith(bottom: 16),
              child: Column(
                children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 12),
                      child: Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor),
                    ),
                    ...widget.payments.map((payment) {
                      final currentUserName = StorageService.getString('user_name') ?? 'Me';
                      final isPayerMe = payment.paidBy.contains('(You)') ||
                          payment.paidBy.toLowerCase() == currentUserName.toLowerCase();
                      final paidBy = isPayerMe ? 'You' : payment.paidBy.replaceAll('(You)', '').trim();
                      final splitTo = payment.splitWith.map((s) {
                        final isPayeeMe = s.contains('(You)') || s.toLowerCase() == currentUserName.toLowerCase();
                        return isPayeeMe ? 'you' : s.replaceAll('(You)', '').trim();
                      }).join(', ');
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '$paidBy paid $splitTo',
                                style: TextStyle(
                                  color: Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xFF374151),
                                  fontWeight: FontWeight.w400,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  CurrencyFormatter.format(payment.amount, symbol: widget.currencySymbol),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: Theme.of(context).colorScheme.onSurface,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => widget.onDelete(context, payment),
                                  borderRadius: BorderRadius.circular(4),
                                  child: const Padding(
                                    padding: EdgeInsets.all(4.0),
                                    child: Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 8),
                      child: Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _DeleteExpenseButton(
                        onTap: () {
                          widget.onBatchDelete(context, widget.payments.toList());
                        },
                        label: widget.payments.length > 1 ? 'Delete Payments' : 'Delete Payment',
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ),
      ],
    ),
  );
}
}
