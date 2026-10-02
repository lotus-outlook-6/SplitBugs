import 'package:flutter/material.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class BalancesCard extends StatelessWidget {
  final GroupModel group;

  const BalancesCard({Key? key, required this.group}) : super(key: key);

  Map<String, double> _calculateBalances(String currentUserName) {
    // member -> net balance
    final Map<String, double> balances = {};
    for (final member in group.members) {
      balances[member] = 0.0;
    }

    for (final expense in group.expenses) {
      final amount = expense.amount;
      final paidBy = expense.paidBy;
      
      if (balances.containsKey(paidBy)) {
        balances[paidBy] = balances[paidBy]! + amount;
      } else {
        balances[paidBy] = amount;
      }

      expense.splits.forEach((member, share) {
        if (balances.containsKey(member)) {
          balances[member] = balances[member]! - share;
        } else {
          balances[member] = -share;
        }
      });
    }

    // Now, simplify debts from perspective of currentUser
    // If we only care about who owes YOU or who YOU owe:
    // This requires a full debt simplification graph for accurate "Person A owes Person B".
    // For now, let's just do a naive logic: 
    // If I have positive balance, others owe me. If I have negative, I owe others.
    // The actual "who owes whom" is complex, but let's implement a simple direct settlement:
    // A owes B directly based on net balances.
    
    return balances;
  }

  List<Debt> _simplifyDebts(Map<String, double> balances) {
    final creditors = <String, double>{};
    final debtors = <String, double>{};
    
    balances.forEach((member, balance) {
      if (balance > 0.01) creditors[member] = balance;
      else if (balance < -0.01) debtors[member] = -balance;
    });

    final List<Debt> debts = [];
    
    // Greedy algorithm
    var cIter = creditors.entries.iterator;
    var dIter = debtors.entries.iterator;
    
    bool hasCreditor = cIter.moveNext();
    bool hasDebtor = dIter.moveNext();
    
    while (hasCreditor && hasDebtor) {
      final creditor = cIter.current.key;
      final debtor = dIter.current.key;
      final cAmount = creditors[creditor]!;
      final dAmount = debtors[debtor]!;
      
      final amount = cAmount < dAmount ? cAmount : dAmount;
      
      debts.add(Debt(from: debtor, to: creditor, amount: amount));
      
      creditors[creditor] = cAmount - amount;
      debtors[debtor] = dAmount - amount;
      
      if (creditors[creditor]! < 0.01) hasCreditor = cIter.moveNext();
      if (debtors[debtor]! < 0.01) hasDebtor = dIter.moveNext();
    }
    
    return debts;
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

  @override
  Widget build(BuildContext context) {
    final myName = StorageService.getString('user_name');
    final displayName = (myName != null && myName.trim().isNotEmpty) ? myName : 'Me';
    final currentUserName = group.members.firstWhere(
      (m) => m.contains(displayName) && m.contains('(You)'), 
      orElse: () => group.members.isNotEmpty ? group.members.first : 'Me'
    );

    final balances = _calculateBalances(currentUserName);
    final allDebts = _simplifyDebts(balances);
    
    // Filter debts related to the current user
    final myDebts = allDebts.where((d) => d.from == currentUserName || d.to == currentUserName).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Balances',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 20),
          
          if (myDebts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No balances to settle right now.',
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 16),
              ),
            )
          else
            ...myDebts.map((debt) {
              final isOwedToMe = debt.to == currentUserName;
              final rawOtherPerson = isOwedToMe ? debt.from : debt.to;
              final otherPerson = rawOtherPerson.replaceAll('(You)', '').trim();
              final symbol = _cleanCurrencySymbol(group.currency);
              final amountStr = '$symbol${debt.amount.toStringAsFixed(2)}';
              
              final initial = otherPerson.isNotEmpty ? otherPerson[0].toUpperCase() : '?';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: isOwedToMe
                          ? const Color(0xFFD1FAE5) // Mint green circle
                          : const Color(0xFFFEE2E2),
                      radius: 18,
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: isOwedToMe ? const Color(0xFF00B074) : const Color(0xFFDC2626),
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 16,
                            fontFamily: 'Inter',
                            color: Color(0xFF111827),
                          ),
                          children: [
                            if (isOwedToMe) ...[
                              TextSpan(
                                text: '$otherPerson owes you ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF111827),
                                  fontSize: 16,
                                ),
                              ),
                              TextSpan(
                                text: amountStr,
                                style: const TextStyle(
                                  color: Color(0xFF00B074), // Emerald green from Image 1
                                  fontWeight: FontWeight.w400, // Not bold!
                                  fontSize: 16,
                                ),
                              ),
                            ] else ...[
                              TextSpan(
                                text: 'You owe $otherPerson ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF111827),
                                  fontSize: 16,
                                ),
                              ),
                              TextSpan(
                                text: amountStr,
                                style: const TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontWeight: FontWeight.w400, // Not bold!
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }
}

class Debt {
  final String from;
  final String to;
  final double amount;
  
  Debt({required this.from, required this.to, required this.amount});
}
