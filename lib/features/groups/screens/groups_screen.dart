import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  Widget _buildTypeIcon(BuildContext context, String type) {
    final color = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5);
    switch (type) {
      case 'Trip':
        return HollowAirplaneIcon(color: color, size: 24, strokeWidth: 1.8);
      case 'Home':
        return Icon(Icons.home_outlined, color: color, size: 24);
      case 'Couple':
        return Icon(Icons.favorite_border, color: color, size: 24);
      default:
        return Icon(Icons.list, color: color, size: 24);
    }
  }

  Widget _buildOverlappingAvatars(BuildContext context, List<String> members) {
    const int maxDisplay = 4;
    final displayMembers = members.take(maxDisplay).toList();
    final remaining = members.length - maxDisplay;
    final surface = Theme.of(context).colorScheme.surface;
    final divider = Theme.of(context).dividerColor;
    final secondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < displayMembers.length; i++)
          Align(
            widthFactor: 0.7,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: surface, width: 2),
                color: surface,
              ),
              child: displayMembers[i].endsWith('(You)')
                  ? UserAvatar(
                      radius: 14,
                      name: StorageService.getString('user_name') ?? displayMembers[i].replaceAll('(You)', '').trim(),
                      base64Image: StorageService.getString('user_pfp_base64'),
                      themeColorHex: StorageService.getString('user_pfp_color'),
                    )
                  : CircleAvatar(
                      radius: 14,
                      backgroundColor: ColorUtils.getColorForString(displayMembers[i]).withValues(alpha: 0.15),
                      child: Text(
                        displayMembers[i].trim().isNotEmpty ? displayMembers[i].trim()[0].toUpperCase() : '?',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: ColorUtils.getColorForString(displayMembers[i]),
                        ),
                      ),
                    ),
            ),
          ),
        if (remaining > 0)
          Align(
            widthFactor: 0.7,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: surface,
                border: Border.all(color: divider, width: 1.5),
              ),
              child: Center(
                child: Text(
                  '+$remaining',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: secondary),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Consumer<GroupsProvider>(
        builder: (context, groupsProvider, child) {
          final groups = groupsProvider.groups;
          final onSurface = Theme.of(context).colorScheme.onSurface;
          final secondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Overall, you are all settled up!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 24),
                if (groups.isEmpty)
                  DashedBorderContainer(
                    color: Colors.grey.withValues(alpha: 0.4),
                    strokeWidth: 1.5,
                    borderRadius: 16.0,
                    dashPattern: const [6.0, 4.0],
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
                    child: Center(
                      child: Text(
                        'No groups yet. Create one to get started!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: secondary,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: groups.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        final hasPending = BalancesCard.calculatePairwiseDebts(group, '').isNotEmpty;
                        bool isExpired = false;
                        int daysLeft = 0;
                        if (group.endDate != null) {
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          final endDate = DateTime(group.endDate!.year, group.endDate!.month, group.endDate!.day);
                          daysLeft = endDate.difference(today).inDays;
                          if (daysLeft < 0) {
                            isExpired = true;
                          }
                        }
                        final applyExpiryRules = isExpired && hasPending;
                        final groupColor = applyExpiryRules ? Colors.grey.shade600 : group.avatarColor;

                        return GestureDetector(
                          onTap: () {
                            context.go('/groups/${group.id}');
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: groupColor.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: groupColor.withValues(alpha: 0.1), width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: groupColor.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Center(
                                        child: Text(
                                          group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
                                          style: TextStyle(
                                            color: groupColor,
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        group.name,
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                          color: onSurface,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    _buildTypeIcon(context, group.type),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Text(
                                      '${group.members.length} member${group.members.length == 1 ? '' : 's'}',
                                      style: TextStyle(fontSize: 15, color: secondary),
                                    ),
                                    if (group.endDate != null && hasPending) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: groupColor.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          isExpired ? 'Expired' : '$daysLeft days left',
                                          style: TextStyle(
                                            color: groupColor.withValues(alpha: 0.8),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _buildOverlappingAvatars(context, group.members),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
