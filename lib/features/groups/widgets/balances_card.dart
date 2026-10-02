import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class BalancesCard extends StatelessWidget {
  final GroupModel group;

  const BalancesCard({Key? key, required this.group}) : super(key: key);

  static List<Debt> calculatePairwiseDebts(GroupModel group, String currentUserName) {
    final owes = <String, Map<String, double>>{};
    for (final m in group.members) {
      owes[m] = {};
      for (final m2 in group.members) {
        owes[m]![m2] = 0.0;
      }
    }

    for (final expense in group.expenses) {
      final paidBy = expense.paidBy;
      if (!owes.containsKey(paidBy)) {
        owes[paidBy] = {};
        for (final m2 in group.members) owes[paidBy]![m2] = 0.0;
      }
      
      expense.splits.forEach((member, share) {
        if (!owes.containsKey(member)) {
          owes[member] = {};
          for (final m2 in group.members) owes[member]![m2] = 0.0;
        }
        if (member != paidBy) {
          owes[member]![paidBy] = (owes[member]![paidBy] ?? 0.0) + share;
        }
      });
    }

    final List<Debt> allDebts = [];
    final seen = <String>{};
    
    final allMembers = owes.keys.toList();
    for (final a in allMembers) {
      for (final b in allMembers) {
        if (a == b) continue;
        final key1 = '$a|$b';
        final key2 = '$b|$a';
        if (seen.contains(key1) || seen.contains(key2)) continue;
        
        seen.add(key1);
        
        final aOwesB = owes[a]![b] ?? 0.0;
        final bOwesA = owes[b]![a] ?? 0.0;
        final net = aOwesB - bOwesA;
        
        if (net > 0.001) {
          allDebts.add(Debt(from: a, to: b, amount: net));
        } else if (net < -0.001) {
          allDebts.add(Debt(from: b, to: a, amount: -net));
        }
      }
    }

    allDebts.sort((d1, d2) {
      final d1HasMe = d1.from == currentUserName || d1.to == currentUserName;
      final d2HasMe = d2.from == currentUserName || d2.to == currentUserName;
      
      if (d1HasMe && !d2HasMe) return -1;
      if (!d1HasMe && d2HasMe) return 1;
      
      if (d1HasMe && d2HasMe) {
        if (d1.to == currentUserName && d2.from == currentUserName) return -1;
        if (d1.from == currentUserName && d2.to == currentUserName) return 1;
      }
      
      return d1.from.compareTo(d2.from);
    });

    return allDebts;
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

  Widget _buildDebtRow(Debt debt, String currentUserName, String currency) {
    final involvesMe = debt.from == currentUserName || debt.to == currentUserName;
    final isOwedToMe = debt.to == currentUserName;
    final doIOwe = debt.from == currentUserName;
    
    final symbol = _cleanCurrencySymbol(currency);
    final amountStr = '$symbol${debt.amount.toStringAsFixed(2)}';
    
    Color avatarBg;
    Color avatarText;
    String initial;
    String debtText;

    if (isOwedToMe) {
      final debtor = debt.from.replaceAll('(You)', '').trim();
      initial = debtor.isNotEmpty ? debtor[0].toUpperCase() : '?';
      avatarBg = const Color(0xFFD1FAE5);
      avatarText = const Color(0xFF00B074);
      debtText = '$debtor owes you';
    } else if (doIOwe) {
      final creditor = debt.to.replaceAll('(You)', '').trim();
      initial = creditor.isNotEmpty ? creditor[0].toUpperCase() : '?';
      avatarBg = const Color(0xFFFEE2E2);
      avatarText = const Color(0xFFDC2626);
      debtText = 'You owe $creditor';
    } else {
      final debtor = debt.from.replaceAll('(You)', '').trim();
      final creditor = debt.to.replaceAll('(You)', '').trim();
      initial = debtor.isNotEmpty ? debtor[0].toUpperCase() : '?';
      avatarBg = const Color(0xFFF3F4F6); // Neutral grey
      avatarText = const Color(0xFF111827);
      debtText = '$debtor owes $creditor';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: avatarBg,
            radius: 18,
            child: Text(
              initial,
              style: TextStyle(
                color: avatarText,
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
                  TextSpan(
                    text: '$debtText ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF111827),
                      fontSize: 16,
                    ),
                  ),
                  TextSpan(
                    text: amountStr,
                    style: GoogleFonts.plusJakartaSans(
                      color: isOwedToMe ? const Color(0xFF10b981) : (doIOwe ? const Color(0xFFDC2626) : const Color(0xFF111827)),
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      height: 20 / 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAllBalancesBottomSheet(BuildContext context, List<Debt> allDebts, String currentUserName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            child: Container(
              height: MediaQuery.of(context).size.height * 0.7,
              child: ScaffoldMessenger(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'All Balances',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          itemCount: allDebts.length,
                          itemBuilder: (context, index) {
                            return _buildDebtRow(allDebts[index], currentUserName, group.currency);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final myName = StorageService.getString('user_name');
    final displayName = (myName != null && myName.trim().isNotEmpty) ? myName : 'Me';
    final currentUserName = group.members.firstWhere(
      (m) => m.contains(displayName) && m.contains('(You)'), 
      orElse: () => group.members.isNotEmpty ? group.members.first : 'Me'
    );

    final allDebts = calculatePairwiseDebts(group, currentUserName);
    final displayedDebts = allDebts.take(5).toList();
    final hasMore = allDebts.length > 5;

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
          
          if (allDebts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No balances to settle right now.',
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 16),
              ),
            )
          else ...[
            ...displayedDebts.map((debt) => _buildDebtRow(debt, currentUserName, group.currency)).toList(),
            if (hasMore)
              InkWell(
                onTap: () => _showAllBalancesBottomSheet(context, allDebts, currentUserName),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Show more balances',
                        style: TextStyle(
                          color: Color(0xFF111827),
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: 20,
                        color: Color(0xFF111827),
                      ),
                    ],
                  ),
                ),
              ),
          ],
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
