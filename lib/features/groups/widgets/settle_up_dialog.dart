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

class _SettleUpDialogState extends State<SettleUpDialog> {
  final Set<Debt> _selectedDebts = {};

  void _recordPayment() {
    if (_selectedDebts.isEmpty) return;
    
    final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
    final activityProvider = Provider.of<ActivityProvider>(context, listen: false);

    for (final debt in _selectedDebts) {
      final expense = ExpenseModel(
        id: DateTime.now().millisecondsSinceEpoch.toString() + _selectedDebts.toList().indexOf(debt).toString(),
        description: 'Payment',
        amount: debt.amount,
        currency: widget.group.currency,
        paidBy: debt.from, // The person who owed pays the person they owed
        splitWith: [debt.to], // Only split with the person they are paying
        splits: {debt.to: debt.amount},
        date: DateTime.now(),
      );
      
      groupsProvider.addExpense(widget.group.id, expense, activityProvider);
    }
    
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('💸', style: TextStyle(fontSize: 32)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Settle Up',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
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
              Text(
                'Select debt to settle:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 12),
              ...widget.allDebts.map((debt) {
                final isSelected = _selectedDebts.contains(debt);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedDebts.remove(debt);
                      } else {
                        _selectedDebts.add(debt);
                      }
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? AppTheme.brandColor : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: const TextStyle(fontSize: 16, fontFamily: 'Inter', color: Colors.black),
                              children: [
                                TextSpan(text: '${debt.from} pays ', style: TextStyle(color: Colors.grey.shade700)),
                                TextSpan(text: debt.to, style: const TextStyle(fontWeight: FontWeight.w600)),
                                TextSpan(text: ' ${widget.group.currency}${debt.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                        if (isSelected)
                          const Icon(Icons.check_circle, color: AppTheme.brandColor),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ],
            
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _selectedDebts.isEmpty ? null : _recordPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                disabledBackgroundColor: Colors.grey.shade300,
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
      ),
    );
  }
}
