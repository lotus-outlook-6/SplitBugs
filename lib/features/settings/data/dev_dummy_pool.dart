import 'dart:convert';
import 'dart:math';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/features/groups/models/comment_entry.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

class DevDummyPool {
  DevDummyPool._();

  static const int poolSize = 50;

  static String get _usedIndicesKey =>
      UserAccountService.scopedKey('dev_seeded_pool_indices');
  static String get _testGroupIdKey =>
      UserAccountService.scopedKey('dev_test_group_id');

  static const List<String> _googleSampleNames = [
    'Alex Mercer',
    'Steve Rogers',
    'John Parker',
    'Emily Watson',
    'Sarah Lin',
    'Mike Ross',
    'David Chen',
    'Rachel Kim',
    'Chris Evans',
    'Emma Stone',
    'Daniel Kim',
    'Sophia Cruz',
    'Noah Brooks',
    'Liam Carter',
    'Maya Patel',
    'Ethan Hunt',
    'Grace Lee',
    'Lucas Cole',
    'Hannah Kim',
    'Oliver Grant',
  ];

  static const List<String> _groupTitles = [
    'Seattle Coffee Run',
    'Pacific Coast Drive',
    'Oakridge Loft',
    'Summit Hackathon',
    'Downtown Brunch',
    'Lakeside Cabin',
    'Airport Shuttle',
    'Studio Loft Rent',
    'Book Club Nights',
    'Sunset Pier Dinner',
    'Cascade Trail Trip',
    'Bowling League',
    'Maple Street House',
    'Friday Pizza Crew',
    'Bayview Retreat',
    'Greenhouse Pantry',
    'Autumn Roadtrip',
    'Westside Gym Buddies',
    'Harbor Boat Day',
    'Mountain Lodge',
    'Midnight Tacos',
    'City Metro Passes',
    'Tech Meetup Snacks',
    'Spring Picnic',
    'Riverfront Stay',
    'Brooklyn Flat 4B',
    'Cinema IMAX Night',
    'Boardgame Weekend',
    'Canyon Hike',
    'Roastery Tasting',
    'Beachfront Villa',
    'Parkside Grill',
    'Winter Ski Chalet',
    'Sunday Farmers Market',
    'Rooftop BBQ',
    'Noodle Bar Crawl',
    'Music Fest Squad',
    'Camping Gear Pool',
    'Bistro Table 7',
    'Desert Stargazing',
    'Train Commute Split',
    'Bakery Morning Box',
    'Art Fair Booth',
    'Tennis Court Booking',
    'Vinyl Fair Finds',
    'Gelato Walk',
    'Botanical Pass',
    'Kayak Rentals',
    'Ferry Crossing',
    'Austin Weekend',
  ];

  static const List<Map<String, dynamic>> _expenseTemplates = [
    {'desc': 'Espresso & croissants', 'cat': 'Coffee', 'low': 120.0, 'high': 950.0},
    {'desc': 'Highway fuel refill', 'cat': 'Gas/fuel', 'low': 400.0, 'high': 3400.0},
    {'desc': 'Group dinner platter', 'cat': 'Dining out', 'low': 450.0, 'high': 4200.0},
    {'desc': 'Weekly groceries', 'cat': 'Groceries', 'low': 380.0, 'high': 2900.0},
    {'desc': 'Metro & bus tickets', 'cat': 'Bus', 'low': 90.0, 'high': 720.0},
    {'desc': 'Fiber wifi bill', 'cat': 'wifi', 'low': 499.0, 'high': 1499.0},
    {'desc': 'Movie theater seats', 'cat': 'Movies', 'low': 280.0, 'high': 1850.0},
    {'desc': 'Bakery pastries', 'cat': 'Sweets', 'low': 150.0, 'high': 840.0},
    {'desc': 'Cab from station', 'cat': 'Taxi', 'low': 140.0, 'high': 1150.0},
    {'desc': 'Sparkling drinks', 'cat': 'Drinks', 'low': 160.0, 'high': 1280.0},
    {'desc': 'Notebook & pens', 'cat': 'Stationary', 'low': 85.0, 'high': 620.0},
    {'desc': 'Weekend stay booking', 'cat': 'Hotel', 'low': 1200.0, 'high': 9600.0},
  ];

  static List<int> getUsedIndices() {
    final raw = StorageService.getString(_usedIndicesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => (e as num).toInt()).where((i) => i >= 0 && i < poolSize).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveUsedIndices(List<int> indices) async {
    await StorageService.setString(_usedIndicesKey, jsonEncode(indices.toSet().toList()..sort()));
  }

  static int remainingCount() {
    return (poolSize - getUsedIndices().length).clamp(0, poolSize);
  }

  static Future<List<int>> pickAndConsumeRandomIndices(int count) async {
    final used = getUsedIndices().toSet();
    final available = [
      for (int i = 0; i < poolSize; i++)
        if (!used.contains(i)) i,
    ];
    if (available.isEmpty) return [];
    available.shuffle(Random());
    final picked = available.take(count).toList();
    used.addAll(picked);
    await _saveUsedIndices(used.toList());
    return picked;
  }

  static String? getActiveTestGroupId() => StorageService.getString(_testGroupIdKey);

  static Future<void> setActiveTestGroupId(String groupId) async {
    await StorageService.setString(_testGroupIdKey, groupId);
  }

  static Future<void> clearPoolStateOnly() async {
    await StorageService.remove(_usedIndicesKey);
    await StorageService.remove(_testGroupIdKey);
  }

  /// Deterministically builds group copy #[index] (`0..49`) with `type: 'Developer'`,
  /// varied activity levels (low vs high), deadlines, expenses, settlements, and comments.
  static GroupModel buildPoolGroup(int index, String meDisplay) {
    final rng = Random(10007 + index * 7919);
    final now = DateTime.now();
    final title = _groupTitles[index % _groupTitles.length];
    final currencyLabel = CurrencyFormatter.defaultCurrencyLabelForUser();
    final symbol = CurrencyFormatter.extractSymbol(currencyLabel);

    // Pick 2 to 4 unique Google sample members alongside current user
    final memberCount = 2 + (index % 3); // 2, 3, or 4 others
    final poolNames = List<String>.from(_googleSampleNames)..shuffle(rng);
    final others = poolNames.take(memberCount).toList();
    final members = [meDisplay, ...others];
    final roles = {
      meDisplay: 'Admin',
      for (int i = 0; i < others.length; i++) others[i]: i == 0 ? 'Editor' : 'Viewer',
    };

    // High vs Low activity tier
    final bool isHighActivity = index % 3 == 1; // ~1/3 high activity, 2/3 low/medium
    final int expenseCount = isHighActivity ? (6 + rng.nextInt(5)) : (1 + rng.nextInt(3));

    // Deadline variety: ~60% have deadlines (some within 2-9 days, some overdue by 1-2 days)
    DateTime? startDate;
    DateTime? endDate;
    if (index % 5 != 0) {
      startDate = now.subtract(Duration(days: 15 + rng.nextInt(15)));
      if (index % 4 == 0) {
        // Already at/past deadline for testing overdue 2x/day reminders
        endDate = now.subtract(Duration(days: rng.nextInt(3)));
      } else {
        // Inside the 10-day reminder window
        endDate = now.add(Duration(days: 1 + rng.nextInt(9)));
      }
    }

    final expenses = <ExpenseModel>[];
    for (int e = 0; e < expenseCount; e++) {
      final tmpl = _expenseTemplates[(index + e * 3) % _expenseTemplates.length];
      final double baseLow = (tmpl['low'] as double);
      final double baseHigh = (tmpl['high'] as double);
      final rawAmt = isHighActivity
          ? baseLow + rng.nextDouble() * (baseHigh - baseLow)
          : (baseLow * 0.4) + rng.nextDouble() * (baseLow * 0.9);
      final amount = (rawAmt / 5).round() * 5.0 + 5.0;

      // Ensure realistic mix of you paying and teammates paying so reminders work naturally
      final payer = (e % 2 == 0) ? others[e % others.length] : meDisplay;
      final share = double.parse((amount / members.length).toStringAsFixed(2));
      final splits = <String, double>{};
      double allocated = 0;
      for (int m = 0; m < members.length; m++) {
        if (m == members.length - 1) {
          splits[members[m]] = double.parse((amount - allocated).toStringAsFixed(2));
        } else {
          splits[members[m]] = share;
          allocated += share;
        }
      }

      expenses.add(
        ExpenseModel(
          id: 'dev_${index}_exp_$e',
          description: tmpl['desc'] as String,
          amount: amount,
          currency: symbol,
          paidBy: payer,
          splitWith: List<String>.from(members),
          splits: splits,
          categoryItem: ExpenseCategory.findItemByName(tmpl['cat'] as String),
          date: now.subtract(Duration(hours: (expenseCount - e) * 3 + rng.nextInt(3))),
        ),
      );
    }

    // Add a sample settlement on high-activity groups
    if (isHighActivity && others.isNotEmpty) {
      final settleAmt = 50.0 + (rng.nextInt(6) * 25.0);
      expenses.add(
        ExpenseModel(
          id: 'dev_${index}_settle_0',
          description: 'Payment',
          amount: settleAmt,
          currency: symbol,
          paidBy: others.first,
          splitWith: [meDisplay],
          splits: {meDisplay: settleAmt},
          date: now.subtract(const Duration(hours: 1)),
        ),
      );
    }

    final comments = <CommentEntry>[
      CommentEntry(
        id: 'dev_${index}_c_0',
        authorName: others.first,
        text: isHighActivity
            ? 'Updated all receipts for $title!'
            : 'Let me know once you review this split.',
        timestamp: now.subtract(const Duration(minutes: 25)),
      ),
    ];

    return GroupModel(
      id: 'dev_pool_$index',
      name: title,
      type: 'Developer',
      currency: currencyLabel,
      members: members,
      roles: roles,
      createdAt: now.subtract(Duration(days: 1 + (index % 10))),
      startDate: startDate,
      endDate: endDate,
      expenses: expenses,
      comments: comments,
      avatarColorValue: ColorUtils.getColorForString(title).toARGB32(),
      lastActivityAt: now.subtract(Duration(minutes: 10 + index)),
    );
  }

  static String _firstName(String fullName) {
    final cleaned = fullName.replaceAll('(You)', '').trim();
    if (cleaned.isEmpty) return 'Someone';
    return cleaned.split(RegExp(r'\s+')).first;
  }

  static String _truncateText(String text, {int maxLen = 52}) {
    final trimmed = text.trim();
    if (trimmed.length <= maxLen) return trimmed;
    return '${trimmed.substring(0, maxLen - 3)}...';
  }

  /// Builds clean, readable notifications synced to a seeded developer group.
  static Future<void> pushSyncedNotificationsForGroup(
    GroupModel group,
    NotificationsProvider notifProvider, {
    bool notifyOs = true,
  }) async {
    final symbol = CurrencyFormatter.extractSymbol(group.currency);
    final nonSettlementExpenses = group.expenses
        .where((e) => e.description.trim().toLowerCase() != 'payment')
        .toList();
    final sampleExp =
        nonSettlementExpenses.isNotEmpty ? nonSettlementExpenses.first : null;
    final actor = group.members.length > 1 ? _firstName(group.members[1]) : 'Alex';

    if (sampleExp != null) {
      final expActor = _firstName(sampleExp.paidBy);
      final amt = CurrencyFormatter.format(sampleExp.amount, symbol: symbol);
      await notifProvider.pushNotification(
        type: AppNotificationType.expense,
        title: 'New Expense',
        body: '$expActor added ${_truncateText(sampleExp.description, maxLen: 26)} · $amt',
        groupId: group.id,
        groupName: group.name,
        expenseId: sampleExp.id,
        isDeveloper: group.type == 'Developer',
        notifyOs: notifyOs,
      );
    }

    if (group.comments.isNotEmpty) {
      final comment = group.comments.last;
      final first = _firstName(comment.authorName);
      await notifProvider.pushNotification(
        type: AppNotificationType.comment,
        title: 'New Comment',
        body: '$first: ${_truncateText(comment.text, maxLen: 48)}',
        groupId: group.id,
        groupName: group.name,
        isDeveloper: group.type == 'Developer',
        notifyOs: notifyOs,
      );
    } else {
      await notifProvider.pushNotification(
        type: AppNotificationType.invite,
        title: 'Group Invite',
        body: '$actor invited you to ${group.name}',
        groupId: group.id,
        groupName: group.name,
        isDeveloper: group.type == 'Developer',
        notifyOs: notifyOs,
      );
    }
  }
}
