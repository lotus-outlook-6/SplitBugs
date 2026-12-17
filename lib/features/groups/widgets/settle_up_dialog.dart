import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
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
      backgroundColor: isSelected
          ? AppTheme.brandColor.withValues(alpha: 0.16)
          : color.withValues(alpha: 0.16),
      child: Text(
        clean.isNotEmpty ? clean[0].toUpperCase() : '?',
        style: TextStyle(
          color: isSelected ? AppTheme.brandColor : color,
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

    HapticFeedback.mediumImpact();
    
    // Play the exact custom sound right as the checkmark begins
    try {
      final player = AudioPlayer();
      player.play(AssetSource('sounds/tick.wav'));
    } catch (e) {
      debugPrint('Error playing sound: $e');
    }
    
    // Add another haptic feedback when the checkmark actually draws
    Future.delayed(const Duration(milliseconds: 300), () {
      HapticFeedback.heavyImpact();
    });

    await Future.delayed(const Duration(seconds: 5));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          reverseDuration: const Duration(milliseconds: 100),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeIn,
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
                  begin: const Offset(0.0, 0.05),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: currentWidget,
        ),
      ),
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
            'Payment of $_currencySymbol${_totalRecordedAmount.toStringAsFixed(2)} recorded!',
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

    return Container(
      key: const ValueKey('amount'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.teal.shade50.withValues(alpha: theme.brightness == Brightness.dark ? 0.2 : 1.0),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('💸', style: TextStyle(fontSize: 20)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter Amount',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Amount paid:',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixText: '$_currencySymbol ',
              prefixStyle: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15, fontWeight: FontWeight.w500),
              filled: true,
              fillColor: theme.colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                borderSide: BorderSide(color: AppTheme.brandColor, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 12),
          Text(
            'Payment for (e.g., Train, Bus):',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _reasonController,
            decoration: InputDecoration(
              hintText: 'e.g., Train, Bus, Dinner',
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              filled: true,
              fillColor: theme.colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                borderSide: BorderSide(color: AppTheme.brandColor, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _recordPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandColor,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Record Payment',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              setState(() {
                _currentStep = DialogStep.selection;
              });
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.dividerColor),
              ),
            ),
            child: Text(
              'Back',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionState(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;

    return Container(
      key: const ValueKey('selection'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.teal.shade50.withValues(alpha: theme.brightness == Brightness.dark ? 0.2 : 1.0),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('💸', style: TextStyle(fontSize: 20)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Settle Up',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Record a cash or online payment to settle a debt.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: secondaryTextColor,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          
          if (widget.allDebts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'All settled up!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: secondaryTextColor),
              ),
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Select debt to settle:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (widget.allDebts.length > 1)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: _toggleAll,
                      child: Container(
                        color: Colors.transparent, // Ensures the whole area is clickable
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: _selectedDebts.length == widget.allDebts.length ? AppTheme.brandColor : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(6),
                                border: _selectedDebts.length == widget.allDebts.length 
                                    ? null 
                                    : Border.all(color: theme.dividerColor, width: 1.5),
                              ),
                              child: _selectedDebts.length == widget.allDebts.length
                                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Select all',
                              style: TextStyle(
                                color: _selectedDebts.length == widget.allDebts.length ? AppTheme.brandColor : secondaryTextColor,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 225),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(right: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: widget.allDebts.map((debt) {
                      final isSelected = _selectedDebts.contains(debt);

                      String cleanName(String name) => name.contains('(You)') ? 'You' : name.trim();
                      final fromName = cleanName(debt.from);
                      final toName = cleanName(debt.to);

                      return MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => _toggleDebt(debt),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.brandColor.withValues(alpha: 0.08) : theme.cardColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? AppTheme.brandColor : theme.dividerColor,
                                width: 1.0,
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
                                          fontWeight: FontWeight.w500,
                                          color: isSelected ? AppTheme.brandColor : theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$_currencySymbol${debt.amount.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: isSelected ? AppTheme.brandColor : secondaryTextColor,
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
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
          
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _selectedDebts.isEmpty 
              ? null 
              : () {
                  if (_selectedDebts.length == 1) {
                    setState(() {
                      _currentStep = DialogStep.amount;
                    });
                  } else {
                    _recordPayment();
                  }
                },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.brandColor,
              disabledBackgroundColor: theme.dividerColor.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: Text(
              _selectedDebts.length > 1 ? 'Record Payments' : 'Next',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.dividerColor),
              ),
            ),
            child: Text(
              'Cancel',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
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
