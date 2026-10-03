import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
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
  Debt? _singleSelectedDebt;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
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
    } else {
      _singleSelectedDebt = null;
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
      
      final expense = ExpenseModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        description: 'Payment',
        amount: customAmount,
        currency: widget.group.currency,
        paidBy: _singleSelectedDebt!.from,
        splitWith: [_singleSelectedDebt!.to],
        splits: {_singleSelectedDebt!.to: customAmount},
        date: DateTime.now(),
      );
      groupsProvider.addExpense(widget.group.id, expense, activityProvider);
    } else {
      for (final debt in _selectedDebts) {
        totalAmount += debt.amount;
        final expense = ExpenseModel(
          id: DateTime.now().millisecondsSinceEpoch.toString() + _selectedDebts.toList().indexOf(debt).toString(),
          description: 'Payment',
          amount: debt.amount,
          currency: widget.group.currency,
          paidBy: debt.from,
          splitWith: [debt.to],
          splits: {debt.to: debt.amount},
          date: DateTime.now(),
        );
        groupsProvider.addExpense(widget.group.id, expense, activityProvider);
      }
    }
    
    setState(() {
      _totalRecordedAmount = totalAmount;
      _currentStep = DialogStep.success;
    });

    await Future.delayed(const Duration(seconds: 3));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget currentWidget;
    switch (_currentStep) {
      case DialogStep.selection:
        currentWidget = _buildSelectionState();
        break;
      case DialogStep.amount:
        currentWidget = _buildAmountState();
        break;
      case DialogStep.success:
        currentWidget = _buildSuccessState();
        break;
    }

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          switchInCurve: Curves.easeInOutCubic,
          switchOutCurve: Curves.easeInOutCubic,
          child: currentWidget,
        ),
      ),
    );
  }

  Widget _buildSuccessState() {
    return Container(
      key: const ValueKey('success'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 48.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF10B981),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 48),
          ),
          const SizedBox(height: 24),
          Text(
            'Payment of ${widget.group.currency}${_totalRecordedAmount.toStringAsFixed(2)} recorded!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountState() {
    return Container(
      key: const ValueKey('amount'),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('💸', style: TextStyle(fontSize: 24)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Enter Amount',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Amount to pay:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixText: '${widget.group.currency} ',
              prefixStyle: const TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w500),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.brandColor, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _recordPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Record Payment',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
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
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: const Text(
              'Back',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionState() {
    return Container(
      key: const ValueKey('selection'),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('💸', style: TextStyle(fontSize: 24)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Settle Up',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Record a cash or online payment to settle a debt.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 24),
          
          if (widget.allDebts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'All settled up!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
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
                    color: Colors.grey.shade800,
                  ),
                ),
                if (widget.allDebts.length > 1)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: _toggleAll,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _selectedDebts.length == widget.allDebts.length ? AppTheme.brandColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_selectedDebts.length == widget.allDebts.length)
                              const Icon(Icons.check, color: Colors.white, size: 16),
                            if (_selectedDebts.length == widget.allDebts.length)
                              const SizedBox(width: 4),
                            Text(
                              'Select all',
                              style: TextStyle(
                                color: _selectedDebts.length == widget.allDebts.length ? Colors.white : AppTheme.brandColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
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
                      final displayInitialName = fromName == 'You' ? toName : fromName;
                      final initial = displayInitialName.isNotEmpty ? displayInitialName[0].toUpperCase() : '?';

                      return MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => _toggleDebt(debt),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.brandColor.withOpacity(0.05) : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? AppTheme.brandColor : Colors.grey.shade200,
                                width: 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: isSelected ? AppTheme.brandColor.withOpacity(0.15) : Colors.grey.shade100,
                                  child: Text(
                                    initial,
                                    style: TextStyle(
                                      color: isSelected ? AppTheme.brandColor : Colors.grey.shade600,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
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
                                          color: isSelected ? AppTheme.brandColor : Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'INR (₹)${debt.amount.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: isSelected ? AppTheme.brandColor : Colors.grey.shade500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(Icons.check_circle, color: AppTheme.brandColor, size: 22)
                                else
                                  Icon(Icons.circle_outlined, color: Colors.grey.shade300, size: 22),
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
          
          const SizedBox(height: 24),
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
              backgroundColor: Colors.black,
              disabledBackgroundColor: Colors.grey.shade300,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: Text(
              _selectedDebts.length == 1 ? 'Next' : 'Record Payments',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }
}
