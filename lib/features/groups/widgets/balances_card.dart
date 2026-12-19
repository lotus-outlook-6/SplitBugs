import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/groups/widgets/split_breakdown_bottom_sheet.dart';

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
        final net = double.parse((aOwesB - bOwesA).toStringAsFixed(2));
        
        if (net > 0.0) {
          allDebts.add(Debt(from: a, to: b, amount: net));
        } else if (net < 0.0) {
          allDebts.add(Debt(from: b, to: a, amount: -net));
        }
      }
    }

    allDebts.sort((d1, d2) {
      // Priority: you owe someone (doIOwe) first, then others owe you, then third-party
      final d1IOwed = d1.from == currentUserName;   // I owe someone
      final d2IOwed = d2.from == currentUserName;
      final d1OwedMe = d1.to == currentUserName;    // someone owes me
      final d2OwedMe = d2.to == currentUserName;

      if (d1IOwed && !d2IOwed) return -1;
      if (!d1IOwed && d2IOwed) return 1;
      if (d1OwedMe && !d2OwedMe) return -1;
      if (!d1OwedMe && d2OwedMe) return 1;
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

  Widget _buildDebtRow(BuildContext context, Debt debt, String currentUserName, String currency) {
    final theme = Theme.of(context);
    final isOwedToMe = debt.to == currentUserName;
    final doIOwe = debt.from == currentUserName;

    final symbol = _cleanCurrencySymbol(currency);
    final amountStr = CurrencyFormatter.format(debt.amount, symbol: symbol);

    final Color avatarBg;
    final Color avatarText;
    final Color amountColor;
    final Color rowBg;
    String initial;
    String nameLabel;
    String subLabel;

    if (isOwedToMe) {
      final debtor = debt.from.replaceAll('(You)', '').trim();
      initial = debtor.isNotEmpty ? debtor[0].toUpperCase() : '?';
      nameLabel = debtor;
      subLabel = 'owes you';
      avatarBg = const Color(0xFFD1FAE5);
      avatarText = const Color(0xFF059669);
      amountColor = const Color(0xFF059669);
      rowBg = theme.brightness == Brightness.dark
          ? const Color(0xFF064E3B).withValues(alpha: 0.25)
          : const Color(0xFFF0FDF4);
    } else if (doIOwe) {
      final creditor = debt.to.replaceAll('(You)', '').trim();
      initial = creditor.isNotEmpty ? creditor[0].toUpperCase() : '?';
      nameLabel = 'You';
      subLabel = 'owe $creditor';
      avatarBg = const Color(0xFFFEE2E2);
      avatarText = const Color(0xFFDC2626);
      amountColor = const Color(0xFFDC2626);
      rowBg = theme.brightness == Brightness.dark
          ? const Color(0xFF7F1D1D).withValues(alpha: 0.25)
          : const Color(0xFFFFF5F5);
    } else {
      final debtor = debt.from.replaceAll('(You)', '').trim();
      final creditor = debt.to.replaceAll('(You)', '').trim();
      initial = debtor.isNotEmpty ? debtor[0].toUpperCase() : '?';
      nameLabel = debtor;
      subLabel = 'owes $creditor';
      avatarBg = theme.colorScheme.surface;
      avatarText = theme.textTheme.bodySmall?.color ?? const Color(0xFF6B7280);
      amountColor = theme.textTheme.bodySmall?.color ?? const Color(0xFF6B7280);
      rowBg = Colors.transparent;
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: rowBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            FeedbackService.lightImpact();
            SplitBreakdownBottomSheet.show(
              context,
              group: group,
              personA: debt.from,
              personB: debt.to,
              currentUserName: currentUserName,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: avatarBg,
                  radius: 20,
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: avatarText,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nameLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: theme.colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subLabel.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subLabel,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w400,
                            fontSize: 12,
                            color: theme.textTheme.bodySmall?.color ?? const Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  amountStr,
                  style: GoogleFonts.plusJakartaSans(
                    color: amountColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAllBalancesBottomSheet(BuildContext context, List<Debt> allDebts, String currentUserName) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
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
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.7,
              child: ScaffoldMessenger(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: Column(
                    children: [
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(top: 12, bottom: 8),
                          decoration: BoxDecoration(
                            color: theme.dividerColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Outstanding Balances',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          itemCount: allDebts.length,
                          itemBuilder: (context, index) {
                            return _buildDebtRow(context, allDebts[index], currentUserName, group.currency);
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
    final theme = Theme.of(context);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Text(
              'Balances',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (allDebts.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Text(
                'All settled up! 🎉',
                style: GoogleFonts.plusJakartaSans(
                  color: theme.textTheme.bodySmall?.color ?? const Color(0xFF9CA3AF),
                  fontSize: 14,
                  height: 20 / 14,
                ),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: displayedDebts
                    .map((debt) => _buildDebtRow(context, debt, currentUserName, group.currency))
                    .toList(),
              ),
            ),
            if (hasMore) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        FeedbackService.lightImpact();
                        _showAllBalancesBottomSheet(context, allDebts, currentUserName);
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Show all balances',
                              style: GoogleFonts.plusJakartaSans(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                fontWeight: FontWeight.w400,
                                fontSize: 14,
                                height: 20 / 14,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ] else
              const SizedBox(height: 12),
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
