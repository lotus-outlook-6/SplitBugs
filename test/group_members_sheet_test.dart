import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/screens/create_group_screen.dart';
import 'package:splitsbug_app/features/groups/screens/group_settings_screen.dart';
import 'package:splitsbug_app/features/groups/widgets/group_members_bottom_sheet.dart';
import 'package:splitsbug_app/features/settings/screens/edit_profile_screen.dart';

void main() {
  group('GroupMembersBottomSheet rubbery detent physics', () {
    test('resists small upward pulls from 0.75 and snaps back until breakaway threshold', () {
      // Gentle upward pull (+6% screen height): rubber factor 0.35 moves extent by +2.1% only.
      final smallLift = GroupMembersBottomSheet.computeRubberExtent(
        GroupMembersBottomSheet.normalExtent,
        GroupMembersBottomSheet.normalExtent + 0.06,
      );
      expect(smallLift, closeTo(0.771, 0.001));
      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.normalExtent,
          extent: smallLift,
          velocity: 0,
        ),
        GroupMembersBottomSheet.normalExtent,
      );

      // Past breakaway threshold (+16% finger pull): crosses 0.80 -> snaps to peek (0.93).
      final breakawayLift = GroupMembersBottomSheet.computeRubberExtent(
        GroupMembersBottomSheet.normalExtent,
        GroupMembersBottomSheet.normalExtent + 0.16,
      );
      expect(breakawayLift, greaterThanOrEqualTo(0.80));
      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.normalExtent,
          extent: breakawayLift,
          velocity: 0,
        ),
        GroupMembersBottomSheet.peekExtent,
      );
    });

    test('resists upward lift from peek (0.93) then expands to full screen (1.0)', () {
      final gentleUp = GroupMembersBottomSheet.computeRubberExtent(
        GroupMembersBottomSheet.peekExtent,
        GroupMembersBottomSheet.peekExtent + 0.05,
      );
      expect(gentleUp, closeTo(0.948, 0.001));
      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.peekExtent,
          extent: gentleUp,
          velocity: 0,
        ),
        GroupMembersBottomSheet.peekExtent,
      );

      final fullUp = GroupMembersBottomSheet.computeRubberExtent(
        GroupMembersBottomSheet.peekExtent,
        GroupMembersBottomSheet.peekExtent + 0.11,
      );
      expect(fullUp, greaterThanOrEqualTo(0.962));
      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.peekExtent,
          extent: fullUp,
          velocity: 0,
        ),
        GroupMembersBottomSheet.fullExtent,
      );
    });

    test('allows pulling smoothly down from full screen back through 0.93, 0.75, and close', () {
      final smallTug = GroupMembersBottomSheet.computeRubberExtent(
        GroupMembersBottomSheet.fullExtent,
        0.96,
      );
      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.fullExtent,
          extent: smallTug,
          velocity: 0,
        ),
        GroupMembersBottomSheet.fullExtent,
      );

      final downToPeek = GroupMembersBottomSheet.computeRubberExtent(
        GroupMembersBottomSheet.fullExtent,
        0.90,
      );
      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.fullExtent,
          extent: downToPeek,
          velocity: 0,
        ),
        GroupMembersBottomSheet.peekExtent,
      );

      final downToNormal = GroupMembersBottomSheet.computeRubberExtent(
        GroupMembersBottomSheet.fullExtent,
        0.74,
      );
      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.fullExtent,
          extent: downToNormal,
          velocity: 0,
        ),
        GroupMembersBottomSheet.normalExtent,
      );

      expect(
        GroupMembersBottomSheet.resolveSnapTarget(
          anchor: GroupMembersBottomSheet.fullExtent,
          extent: 0.45,
          velocity: 0,
        ),
        0.0,
      );
    });
  });

  group('GroupMembersBottomSheet widget full screen transition', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'user_name': 'Test Mac'});
      await StorageService.init();
    });

    testWidgets('loses top rounded corners in full screen while keeping drag pill visible and restores on drag down', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final group = GroupModel(
        id: 'g1',
        name: 'Silchar',
        type: 'Trip',
        currency: 'INR',
        members: const ['Test Mac (You)', 'Anupam', 'Pritam'],
        createdAt: DateTime(2026, 12, 1),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => GroupsProvider(),
          child: MaterialApp(
            home: Scaffold(
              body: GroupMembersBottomSheet(
                group: group,
                onInviteMember: (_, _, _, _) {},
              ),
            ),
          ),
        ),
      );

      // Initially at 0.75 with rounded 24px corners and drag handle pill visible.
      FractionallySizedBox box = tester.widget(find.byType(FractionallySizedBox));
      expect(box.heightFactor, closeTo(0.75, 0.01));
      expect(find.text('Group Members'), findsOneWidget);

      // Drag up to peek extent (0.93) first.
      await tester.drag(find.text('Group Members'), const Offset(0, -160));
      await tester.pumpAndSettle();
      box = tester.widget(find.byType(FractionallySizedBox));
      expect(box.heightFactor, closeTo(0.93, 0.01));

      // Drag up past breakaway from 0.93 -> enters full screen (1.0) with sharp corners.
      await tester.drag(find.text('Group Members'), const Offset(0, -120));
      await tester.pumpAndSettle();
      box = tester.widget(find.byType(FractionallySizedBox));
      expect(box.heightFactor, closeTo(1.0, 0.001));

      final outerCard = tester.widget<Container>(
        find.descendant(
          of: find.byType(FractionallySizedBox),
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.clipBehavior == Clip.antiAlias,
          ),
        ),
      );
      final decoration = outerCard.decoration as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.zero);

      // Drag handle title & pill are still present in full screen and can pull back down.
      await tester.drag(find.text('Group Members'), const Offset(0, 90));
      await tester.pumpAndSettle();
      box = tester.widget(find.byType(FractionallySizedBox));
      expect(box.heightFactor, closeTo(0.93, 0.01));

      final restoredCard = tester.widget<Container>(
        find.descendant(
          of: find.byType(FractionallySizedBox),
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.clipBehavior == Clip.antiAlias,
          ),
        ),
      );
      final restoredDecoration = restoredCard.decoration as BoxDecoration;
      expect(
        restoredDecoration.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(24)),
      );
    });
  });

  group('CreateGroupScreen Edit mode hides Group members', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'user_name': 'Test Mac'});
      await StorageService.init();
    });

    testWidgets('hides Group members section when editing an existing group', (tester) async {
      final group = GroupModel(
        id: 'g1',
        name: 'Silchar',
        type: 'Other',
        currency: 'INR (₹)',
        members: const ['Test Mac (You)', 'Anupam', 'Pritam'],
        createdAt: DateTime(2026, 12, 1),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => GroupsProvider(),
          child: MaterialApp(
            home: CreateGroupScreen(onClose: () {}, existingGroup: group),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit your group'), findsOneWidget);
      expect(find.text('Group members'), findsNothing);
      expect(find.text('Add a person by name...'), findsNothing);
    });
  });

  group('GroupSettingsScreen camera photo menu and GroupModel persistence', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'user_name': 'Test Mac'});
      await StorageService.init();
    });

    test('GroupModel serializes and clears avatarBase64', () {
      final g = GroupModel(
        id: 'g1',
        name: 'Silchar',
        type: 'Other',
        currency: 'INR (₹)',
        members: const ['Test Mac (You)'],
        createdAt: DateTime(2026, 12, 1),
        avatarBase64: 'ZmFrZV9pbWFnZQ==',
      );
      final roundTrip = GroupModel.fromJson(g.toJson());
      expect(roundTrip.avatarBase64, 'ZmFrZV9pbWFnZQ==');

      final cleared = roundTrip.copyWith(clearAvatar: true);
      expect(cleared.avatarBase64, isNull);
    });

    testWidgets('shows camera badge on group icon and opens Camera/Gallery/Change color theme sheet', (tester) async {
      final provider = GroupsProvider();
      await provider.addGroup(
        GroupModel(
          id: 'g1',
          name: 'Silchar',
          type: 'Other',
          currency: 'INR (₹)',
          members: const ['Test Mac (You)', 'Anupam'],
          createdAt: DateTime(2026, 12, 1),
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(
            home: GroupSettingsScreen(groupId: 'g1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cameraIcon = find.byIcon(Icons.camera_alt_outlined);
      expect(cameraIcon, findsOneWidget);

      await tester.tap(cameraIcon);
      await tester.pumpAndSettle();

      expect(find.text('Group picture'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('Change color theme'), findsOneWidget);

      final beforeColor = provider.groups.first.avatarColorValue;
      await tester.tap(find.text('Change color theme'));
      await tester.pumpAndSettle();
      expect(provider.groups.first.avatarColorValue, isNot(equals(beforeColor)));
    });

    testWidgets('EditProfileScreen opens Profile picture sheet with Camera, Gallery, and Change color theme', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: EditProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.camera_alt_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Profile picture'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('Change color theme'), findsOneWidget);
    });
  });
}
