import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:splitsbug_app/core/services/android_toast_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/widgets/category_icon_widget.dart';

class _BreakdownLineItem {
  final ExpenseModel expense;
  final String calculationDetail;
  final double signedDelta; // Positive = personA owes personB; Negative = personB owes personA

  const _BreakdownLineItem({
    required this.expense,
    required this.calculationDetail,
    required this.signedDelta,
  });
}

class SplitBreakdownBottomSheet extends StatefulWidget {
  final GroupModel group;
  final String personA; // Usually currentUser ("You") or debt.from
  final String? personB; // Counterpart member, or null for personA's overall summary
  final String currentUserName;

  const SplitBreakdownBottomSheet({
    super.key,
    required this.group,
    required this.personA,
    this.personB,
    required this.currentUserName,
  });

  static Future<void> show(
    BuildContext context, {
    required GroupModel group,
    required String personA,
    String? personB,
    required String currentUserName,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SplitBreakdownBottomSheet(
        group: group,
        personA: personA,
        personB: personB,
        currentUserName: currentUserName,
      ),
    );
  }

  @override
  State<SplitBreakdownBottomSheet> createState() => _SplitBreakdownBottomSheetState();
}

class _SplitBreakdownBottomSheetState extends State<SplitBreakdownBottomSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late Animation<double> _animation;
  double _currentExtent = 0.72;
  bool _isPopping = false;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _safePop() {
    if (!_isPopping && mounted && Navigator.of(context).canPop()) {
      _isPopping = true;
      Navigator.of(context).pop();
    }
  }

  void _animateTo(double targetExtent, {VoidCallback? onComplete}) {
    final start = _currentExtent;
    _animation = Tween<double>(begin: start, end: targetExtent).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    )..addListener(() {
        if (mounted) {
          setState(() {
            _currentExtent = _animation.value;
          });
        }
      });
    _animController.forward(from: 0).then((_) {
      if (mounted) onComplete?.call();
    });
  }

  String _shareLabel(String member) {
    if (member == widget.currentUserName || member.endsWith('(You)')) {
      final savedName = (StorageService.getString('user_name') ?? '').trim();
      if (savedName.isNotEmpty) return savedName;
    }
    return member.replaceAll('(You)', '').trim();
  }

  String _buildShareableSummary({
    required List<_BreakdownLineItem> items,
    required bool isPairwise,
    required String symbol,
    required double net,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('*PAYMENT DETAILS*');
    buffer.writeln('Group: ${widget.group.name}');
    buffer.writeln();

    String fmt(double v) => CurrencyFormatter.format(v, symbol: symbol);
    double round2(double v) => double.parse(v.toStringAsFixed(2));

    final aLabel = _shareLabel(widget.personA);
    final bLabel = isPairwise ? _shareLabel(widget.personB!) : '';

    String shareSummaryLabel;
    if (net.abs() < 0.01) {
      shareSummaryLabel = 'All settled up';
    } else if (isPairwise) {
      shareSummaryLabel = net > 0 ? '$aLabel owes $bLabel' : '$bLabel owes $aLabel';
    } else {
      shareSummaryLabel = net > 0 ? '$aLabel owes overall' : 'Owed to $aLabel overall';
    }
    final totalAmountStr = fmt(net.abs());

    if (isPairwise) {
      final paidByA = items.where((i) => i.signedDelta < 0).toList();
      final paidByB = items.where((i) => i.signedDelta > 0).toList();

      final sumA = round2(
        paidByA.fold<double>(0.0, (s, i) => s + round2(i.signedDelta.abs())),
      );
      final sumB = round2(
        paidByB.fold<double>(0.0, (s, i) => s + round2(i.signedDelta.abs())),
      );

      final bool bFirst = sumB >= sumA;
      final firstItems = bFirst ? paidByB : paidByA;
      final firstLabel = bFirst ? bLabel : aLabel;
      final firstSum = bFirst ? sumB : sumA;

      final secondItems = bFirst ? paidByA : paidByB;
      final secondLabel = bFirst ? aLabel : bLabel;
      final secondSum = bFirst ? sumA : sumB;

      if (firstItems.isNotEmpty) {
        buffer.writeln('*Paid by $firstLabel*');
        for (final item in firstItems) {
          final title = item.expense.isPayment ? 'Payment Settlement' : item.expense.description;
          buffer.writeln('+ $title: ${fmt(round2(item.signedDelta.abs()))}');
        }
        buffer.writeln();
        buffer.writeln('*Subtotal: ${fmt(firstSum)}*');
      }

      if (secondItems.isNotEmpty) {
        if (firstItems.isNotEmpty) buffer.writeln();
        buffer.writeln('*Paid by $secondLabel*');
        for (final item in secondItems) {
          final title = item.expense.isPayment ? 'Payment Settlement' : item.expense.description;
          buffer.writeln('\u2212 $title: ${fmt(round2(item.signedDelta.abs()))}');
        }
        buffer.writeln();
        buffer.writeln('*Subtotal: ${fmt(secondSum)}*');
      }

      if (firstItems.isNotEmpty && secondItems.isNotEmpty) {
        buffer.writeln();
        buffer.writeln(
          '*Calculation:* ${fmt(firstSum)} - ${fmt(secondSum)} = ${fmt(round2((firstSum - secondSum).abs()))}',
        );
      }
    } else {
      final lentItems = items.where((i) => i.signedDelta < 0).toList();
      final owedItems = items.where((i) => i.signedDelta > 0).toList();

      final sumLent = round2(
        lentItems.fold<double>(0.0, (s, i) => s + round2(i.signedDelta.abs())),
      );
      final sumOwed = round2(
        owedItems.fold<double>(0.0, (s, i) => s + round2(i.signedDelta.abs())),
      );

      if (lentItems.isNotEmpty) {
        buffer.writeln('*Paid by $aLabel*');
        for (final item in lentItems) {
          final title = item.expense.isPayment ? 'Payment Settlement' : item.expense.description;
          buffer.writeln('+ $title: ${fmt(round2(item.signedDelta.abs()))}');
        }
        buffer.writeln();
        buffer.writeln('*Subtotal: ${fmt(sumLent)}*');
      }

      if (owedItems.isNotEmpty) {
        if (lentItems.isNotEmpty) buffer.writeln();
        buffer.writeln('*Shares owed by $aLabel*');
        for (final item in owedItems) {
          final title = item.expense.isPayment ? 'Payment Settlement' : item.expense.description;
          buffer.writeln('\u2212 $title: ${fmt(round2(item.signedDelta.abs()))}');
        }
        buffer.writeln();
        buffer.writeln('*Subtotal: ${fmt(sumOwed)}*');
      }

      if (lentItems.isNotEmpty && owedItems.isNotEmpty) {
        final larger = sumLent >= sumOwed ? sumLent : sumOwed;
        final smaller = sumLent >= sumOwed ? sumOwed : sumLent;
        buffer.writeln();
        buffer.writeln(
          '*Calculation:* ${fmt(larger)} - ${fmt(smaller)} = ${fmt(round2((larger - smaller).abs()))}',
        );
      }
    }

    buffer.writeln();
    buffer.write('*TOTAL: $totalAmountStr ($shareSummaryLabel)*');
    return buffer.toString();
  }

  String _firstName(String member) {
    final full = _shareLabel(member).trim();
    if (full.isEmpty) return 'Member';
    return full.split(RegExp(r'\s+')).first;
  }

  Future<void> _copySummary(String text, bool isPairwise) async {
    FeedbackService.mediumImpact();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    final firstA = _firstName(widget.personA);
    final toastMsg = isPairwise && widget.personB != null
        ? 'ES of $firstA and ${_firstName(widget.personB!)} is copied'
        : 'ES of $firstA is copied';
    await AndroidToastService.show(context, toastMsg);
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  String _cleanCurrencySymbol(String currency) {
    if (currency.contains('AUD') || currency.contains('A\$')) return 'A\$';
    if (currency.contains('CAD') || currency.contains('C\$')) return 'C\$';
    final matchInParen = RegExp(r'\((.*?)\)').firstMatch(currency);
    if (matchInParen != null) return matchInParen.group(1)!;
    final match = RegExp(r'[\u20B9$€£¥]').firstMatch(currency);
    if (match != null) return match.group(0)!;
    final cleaned = currency.replaceAll(RegExp(r'[\(\)]'), '').trim();
    return cleaned.isNotEmpty ? cleaned : '₹';
  }

  String _shortName(String member) {
    if (member == widget.currentUserName || member.endsWith('(You)')) {
      return 'You';
    }
    return member.replaceAll('(You)', '').trim();
  }

  List<_BreakdownLineItem> _buildPairwiseItems(String a, String b, String symbol) {
    final items = <_BreakdownLineItem>[];

    final sortedExpenses = [...widget.group.expenses]
      ..sort((e1, e2) => e1.date.compareTo(e2.date));

    for (final expense in sortedExpenses) {
      final paidBy = expense.paidBy;
      final splitCount = expense.splits.length;

      if (paidBy == b && expense.splits.containsKey(a)) {
        final share = expense.splits[a] ?? 0.0;
        if (share <= 0) continue;
        final bName = _shortName(b);
        final aName = _shortName(a);
        final splitSuffix = splitCount == 1
            ? (aName == 'You' ? 'for you' : 'for 1 member')
            : 'for $splitCount members';
        final amtFmt = CurrencyFormatter.format(expense.amount, symbol: symbol);
        final detail = expense.isPayment
            ? '$bName paid $aName $amtFmt'
            : '$bName paid $amtFmt $splitSuffix';
        items.add(_BreakdownLineItem(
          expense: expense,
          calculationDetail: detail,
          signedDelta: share,
        ));
      } else if (paidBy == a && expense.splits.containsKey(b)) {
        final share = expense.splits[b] ?? 0.0;
        if (share <= 0) continue;
        final aName = _shortName(a);
        final bName = _shortName(b);
        final splitSuffix = splitCount == 1
            ? (bName == 'You' ? 'for you' : 'for 1 member')
            : 'for $splitCount members';
        final amtFmt = CurrencyFormatter.format(expense.amount, symbol: symbol);
        final detail = expense.isPayment
            ? '$aName paid $bName $amtFmt'
            : '$aName paid $amtFmt $splitSuffix';
        items.add(_BreakdownLineItem(
          expense: expense,
          calculationDetail: detail,
          signedDelta: -share,
        ));
      }
    }

    return items;
  }

  List<_BreakdownLineItem> _buildOverallItems(String person, String symbol) {
    final items = <_BreakdownLineItem>[];

    final sortedExpenses = [...widget.group.expenses]
      ..sort((e1, e2) => e1.date.compareTo(e2.date));

    for (final expense in sortedExpenses) {
      final splitCount = expense.splits.length;
      final personName = _shortName(person);

      if (expense.paidBy == person) {
        final ownShare = expense.splits[person] ?? 0.0;
        final lentAmount = expense.amount - ownShare;
        if (lentAmount <= 0.001) continue;
        final splitSuffix = splitCount == 1
            ? 'for 1 member'
            : 'for $splitCount members';
        final amtFmt = CurrencyFormatter.format(expense.amount, symbol: symbol);
        final detail = expense.isPayment
            ? '$personName paid $amtFmt'
            : '$personName paid $amtFmt $splitSuffix';
        items.add(_BreakdownLineItem(
          expense: expense,
          calculationDetail: detail,
          signedDelta: -lentAmount, // Negative = owed TO person
        ));
      } else if (expense.splits.containsKey(person)) {
        final share = expense.splits[person] ?? 0.0;
        if (share <= 0.001) continue;
        final payerName = _shortName(expense.paidBy);
        final splitSuffix = splitCount == 1
            ? (personName == 'You' ? 'for you' : 'for 1 member')
            : 'for $splitCount members';
        final amtFmt = CurrencyFormatter.format(expense.amount, symbol: symbol);
        final detail = expense.isPayment
            ? '$payerName paid $personName $amtFmt'
            : '$payerName paid $amtFmt $splitSuffix';
        items.add(_BreakdownLineItem(
          expense: expense,
          calculationDetail: detail,
          signedDelta: share, // Positive = person owes
        ));
      }
    }

    return items;
  }

  Widget _buildAvatar(String member, {double radius = 18}) {
    final isMe = member == widget.currentUserName || member.endsWith('(You)');
    if (isMe) {
      return UserAvatar(
        radius: radius,
        name: StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim(),
        base64Image: StorageService.getString('user_pfp_base64'),
        themeColorHex: StorageService.getString('user_pfp_color'),
      );
    }
    final clean = member.replaceAll('(You)', '').trim();
    final color = ColorUtils.getColorForString(clean);
    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.18),
      child: Text(
        clean.isNotEmpty ? clean[0].toUpperCase() : '?',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.78,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? theme.colorScheme.surfaceContainerHighest : Colors.white;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.08);
    final secondaryText = theme.textTheme.bodySmall?.color ?? Colors.grey.shade500;
    final symbol = _cleanCurrencySymbol(widget.group.currency);

    final isPairwise = widget.personB != null && widget.personA != widget.personB;
    final items = isPairwise
        ? _buildPairwiseItems(widget.personA, widget.personB!, symbol)
        : _buildOverallItems(widget.personA, symbol);

    final rawNet = items.fold<double>(0.0, (sum, item) => sum + item.signedDelta);
    final net = double.parse(rawNet.toStringAsFixed(2));

    final aName = _shortName(widget.personA);
    final bName = isPairwise ? _shortName(widget.personB!) : '';

    String summaryLabel;
    Color summaryColor;
    if (net.abs() < 0.01) {
      summaryLabel = 'All settled up';
      summaryColor = AppTheme.successColor;
    } else if (isPairwise) {
      if (net > 0) {
        summaryLabel = aName == 'You'
            ? 'You owe $bName'
            : '$aName owes ${bName == "You" ? "you" : bName}';
        summaryColor = (aName == 'You') ? AppTheme.dangerColor : theme.colorScheme.onSurface;
        if (bName == 'You') summaryColor = AppTheme.successColor;
      } else {
        summaryLabel = bName == 'You'
            ? 'You owe $aName'
            : '$bName owes ${aName == "You" ? "you" : aName}';
        summaryColor = (bName == 'You') ? AppTheme.dangerColor : theme.colorScheme.onSurface;
        if (aName == 'You') summaryColor = AppTheme.successColor;
      }
    } else {
      if (net > 0) {
        summaryLabel = aName == 'You' ? 'Overall you owe' : 'Overall $aName owes';
        summaryColor = AppTheme.dangerColor;
      } else {
        summaryLabel = aName == 'You' ? 'Overall owed to you' : 'Overall owed to $aName';
        summaryColor = AppTheme.successColor;
      }
    }

    final totalAmountStr = CurrencyFormatter.format(net.abs(), symbol: symbol);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final statusBarHeight = MediaQuery.of(context).viewPadding.top;
    final sheetTopY = screenHeight * (1.0 - _currentExtent);
    final coversStatusBar =
        sheetTopY <= (statusBarHeight > 0 ? statusBarHeight : 24.0);
    final topOverlaySurface = coversStatusBar
        ? theme.scaffoldBackgroundColor
        : Color.alphaBlend(Colors.black54, theme.scaffoldBackgroundColor);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleForSurface(
        topOverlaySurface,
        bottomSurfaceColor: theme.scaffoldBackgroundColor,
      ),
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _safePop,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: _currentExtent,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: Container(
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    // Drag handle & header
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: (details) {
                        final screenHeight = MediaQuery.of(context).size.height;
                        final delta = -details.primaryDelta! / screenHeight;
                        setState(() {
                          _currentExtent = (_currentExtent + delta).clamp(0.2, 0.94);
                        });
                      },
                      onVerticalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        if (velocity > 300 || _currentExtent < 0.5) {
                          _animateTo(0.0, onComplete: _safePop);
                        } else if (velocity < -300 || _currentExtent > 0.85) {
                          _animateTo(0.94);
                        } else {
                          _animateTo(0.72);
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                        decoration: BoxDecoration(
                          color: theme.scaffoldBackgroundColor,
                          border: Border(
                            bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.6)),
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade400.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _buildAvatar(widget.personA, radius: 16),
                                if (isPairwise) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: secondaryText,
                                    ),
                                  ),
                                  _buildAvatar(widget.personB!, radius: 16),
                                ],
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isPairwise ? 'Expenses & Settlements' : 'Split Activity',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        isPairwise
                                            ? 'between $aName and $bName'
                                            : 'for $aName in ${widget.group.name}',
                                        style: TextStyle(fontSize: 12.5, color: secondaryText),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (items.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () {
                                        final text = _buildShareableSummary(
                                          items: items,
                                          isPairwise: isPairwise,
                                          symbol: symbol,
                                          net: net,
                                        );
                                        _copySummary(text, isPairwise);
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 220),
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: _copied
                                              ? AppTheme.successColor.withValues(alpha: 0.14)
                                              : AppTheme.brandColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: _copied
                                                ? AppTheme.successColor.withValues(alpha: 0.4)
                                                : AppTheme.brandColor.withValues(alpha: 0.3),
                                          ),
                                        ),
                                        child: Center(
                                          child: AnimatedSwitcher(
                                            duration: const Duration(milliseconds: 220),
                                            switchInCurve: Curves.easeOutBack,
                                            switchOutCurve: Curves.easeIn,
                                            transitionBuilder: (child, anim) => ScaleTransition(
                                              scale: anim,
                                              child: FadeTransition(opacity: anim, child: child),
                                            ),
                                            child: Icon(
                                              _copied ? Icons.check_rounded : Icons.copy_rounded,
                                              key: ValueKey<bool>(_copied),
                                              size: 18,
                                              color: _copied
                                                  ? AppTheme.successColor
                                                  : AppTheme.brandColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Activity panel card with scrollable items and pinned Total row
                    Expanded(
                      child: items.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  isPairwise
                                      ? 'No shared expenses or payments between $aName and $bName yet.'
                                      : 'No expenses or payments recorded for $aName yet.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: secondaryText, fontSize: 14),
                                ),
                              ),
                            )
                          : Padding(
                              padding: EdgeInsets.fromLTRB(
                                20,
                                16,
                                20,
                                20 + MediaQuery.of(context).padding.bottom,
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: cardBorder),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isDark
                                            ? Colors.black.withValues(alpha: 0.25)
                                            : Colors.black.withValues(alpha: 0.04),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: ScrollConfiguration(
                                          behavior: ScrollConfiguration.of(context).copyWith(
                                            scrollbars: false,
                                          ),
                                          child: ListView.separated(
                                            shrinkWrap: true,
                                            physics: const BouncingScrollPhysics(),
                                            padding: EdgeInsets.zero,
                                            itemCount: items.length,
                                            separatorBuilder: (context, index) => Divider(
                                              height: 1,
                                              thickness: 1,
                                              color: cardBorder,
                                            ),
                                            itemBuilder: (context, index) {
                                              final item = items[index];
                                              final expense = item.expense;
                                              final delta = item.signedDelta;
                                              final isDebitForA = delta > 0;
                                              final amountColor = isDebitForA
                                                  ? AppTheme.dangerColor
                                                  : AppTheme.successColor;
                                              final prefix = isPairwise
                                                  ? (isDebitForA ? '+' : '-')
                                                  : (isDebitForA ? '-' : '+');

                                              return Padding(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 14,
                                                ),
                                                child: Row(
                                                  crossAxisAlignment: CrossAxisAlignment.center,
                                                  children: [
                                                    SizedBox(
                                                      width: 36,
                                                      height: 40,
                                                      child: Column(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        children: [
                                                          Text(
                                                            expense.date.month == 9
                                                                ? 'SEPT'
                                                                : DateFormat('MMM')
                                                                    .format(expense.date)
                                                                    .toUpperCase(),
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight: FontWeight.w500,
                                                              color: secondaryText,
                                                              letterSpacing: 0.4,
                                                            ),
                                                          ),
                                                          const SizedBox(height: 2),
                                                          Text(
                                                            expense.date.day.toString(),
                                                            style: TextStyle(
                                                              fontSize: 18,
                                                              fontWeight: FontWeight.w600,
                                                              color: theme.colorScheme.onSurface,
                                                              height: 1.0,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 10),
                                                    CategoryIconWidget(
                                                      item: expense.categoryItem,
                                                      isPayment: expense.isPayment,
                                                      size: 20,
                                                      containerSize: 40,
                                                      borderRadius: 12,
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            expense.isPayment
                                                                ? 'Payment Settlement'
                                                                : expense.description,
                                                            style: GoogleFonts.plusJakartaSans(
                                                              fontSize: 15,
                                                              fontWeight: FontWeight.w600,
                                                              color: theme.colorScheme.onSurface,
                                                            ),
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                          const SizedBox(height: 3),
                                                          Text(
                                                            item.calculationDetail,
                                                            style: TextStyle(
                                                              fontSize: 12.5,
                                                              color: secondaryText,
                                                              height: 1.35,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Text(
                                                      '$prefix${CurrencyFormatter.format(delta.abs(), symbol: symbol)}',
                                                      style: GoogleFonts.plusJakartaSans(
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w700,
                                                        color: amountColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),

                                      Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: cardBorder,
                                      ),

                                      // Sticky Total row attached to bottom of the card
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 16,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Total',
                                                    style: GoogleFonts.plusJakartaSans(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w700,
                                                      color: theme.colorScheme.onSurface,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    summaryLabel,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w500,
                                                      color: secondaryText,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              totalAmountStr,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 19,
                                                fontWeight: FontWeight.w800,
                                                color: summaryColor,
                                              ),
                                            ),
                                          ],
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
            ),
          ),
        ),
      ),
    ),
    );
  }
}
