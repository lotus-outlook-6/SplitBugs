import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/core/utils/id_utils.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';

class CreateGroupScreen extends StatefulWidget {
  final VoidCallback onClose;
  final GroupModel? existingGroup;
  final ValueChanged<bool>? onNameValidityChanged;
  
  const CreateGroupScreen({
    super.key,
    required this.onClose,
    this.existingGroup,
    this.onNameValidityChanged,
  });

  @override
  State<CreateGroupScreen> createState() => CreateGroupScreenState();
}

class CreateGroupScreenState extends State<CreateGroupScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _groupNameController = TextEditingController();
  
  // State variables
  String _groupName = '';
  String _selectedType = 'Other';
  bool _isTripDatesEnabled = false;
  DateTime? _startDate = DateTime.now();
  DateTime? _endDate;
  final TextEditingController _startDateController = TextEditingController(text: 'Today');
  final TextEditingController _endDateController = TextEditingController();
  final TextEditingController _memberController = TextEditingController();
  final FocusNode _memberFocusNode = FocusNode();
  final ScrollController _membersScrollController = ScrollController();
  final List<String> _members = [];

  String _selectedCurrency = 'INR (₹)';
  bool _isCurrencyDropdownOpen = false;
  final List<String> _currencies = ['INR (₹)', 'USD (\$)', 'EUR (€)', 'GBP (£)', 'AUD (\$)', 'CAD (\$)'];

  Color _avatarColor = Colors.grey.shade100;
  late String _groupId;
  final LayerLink _currencyLayerLink = LayerLink();

  late AnimationController _animationController;
  bool _canSave = false;

  void saveGroup() {
    _saveGroup();
  }

  @override
  void initState() {
    super.initState();
    
    if (widget.existingGroup != null) {
      _groupId = widget.existingGroup!.id;
      _groupName = widget.existingGroup!.name;
      _groupNameController.text = _groupName;
      _canSave = _groupName.trim().isNotEmpty;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onNameValidityChanged?.call(_canSave);
      });
      _selectedType = widget.existingGroup!.type;
      _selectedCurrency = widget.existingGroup!.currency;
      _members.addAll(widget.existingGroup!.members);
      _startDate = widget.existingGroup!.startDate;
      _endDate = widget.existingGroup!.endDate;
      _isTripDatesEnabled = _startDate != null;
      if (_startDate != null) {
        _startDateController.text = '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}';
      }
      if (_endDate != null) {
        _endDateController.text = '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}';
      }
    } else {
      _groupId = DateTime.now().millisecondsSinceEpoch.toString();
      _selectedCurrency = CurrencyFormatter.defaultCurrencyLabelForUser();
      final myName = StorageService.getString('user_name');
      final displayName = (myName != null && myName.trim().isNotEmpty) ? myName : 'Me';
      _members.add('$displayName (You)');
    }
    if (widget.existingGroup != null) {
      _avatarColor = widget.existingGroup!.avatarColor;
    } else {
      _avatarColor = ColorUtils.getRandomColor();
    }

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    // Smoothly cascade elements in as the card bursts open from the button
    Future.delayed(const Duration(milliseconds: 60), () {
      if (mounted) {
        _animationController.forward();
      }
    });

    _groupNameController.addListener(() {
      final text = _groupNameController.text;
      final isValid = text.trim().isNotEmpty;
      if (isValid != _canSave) {
        _canSave = isValid;
        widget.onNameValidityChanged?.call(isValid);
      }
      setState(() {
        final oldTrimmed = _groupName.trim();
        final newTrimmed = text.trim();
        
        if (oldTrimmed.isEmpty && newTrimmed.isNotEmpty) {
          _avatarColor = ColorUtils.getRandomColor();
        } else if (oldTrimmed.isNotEmpty && newTrimmed.isNotEmpty) {
          if (oldTrimmed[0].toUpperCase() != newTrimmed[0].toUpperCase()) {
            _avatarColor = ColorUtils.getRandomColor();
          }
        }
        
        _groupName = text;
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _groupNameController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _memberController.dispose();
    _memberFocusNode.dispose();
    _membersScrollController.dispose();
    super.dispose();
  }

  Widget _buildStaggeredItem(int index, Widget child) {
    final start = (index * 0.08).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0.0, 0.08), end: Offset.zero).animate(animation),
        child: child,
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final now = DateTime.now();
    final initialDate = isStart ? (_startDate ?? now) : (_endDate ?? _startDate ?? now);
    
    DateTime firstDate = DateTime(2000);
    if (!isStart && _startDate != null) {
      firstDate = _startDate!;
    }
    
    // Ensure initialDate is not before firstDate (can happen if state changes unexpectedly)
    final safeInitialDate = initialDate.isBefore(firstDate) ? firstDate : initialDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitialDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: AppTheme.brandColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      FeedbackService.selectionClick();
      final isPickedToday = picked.year == now.year && picked.month == now.month && picked.day == now.day;
      final formatted = isPickedToday ? 'Today' : '${picked.day}/${picked.month}/${picked.year}';

      setState(() {
        if (isStart) {
          _startDate = picked;
          _startDateController.text = formatted;
          if (_endDate != null && picked.isAfter(_endDate!)) {
            _endDate = picked; // ensure end date isn't before start date
            final isEndToday = _endDate!.year == now.year && _endDate!.month == now.month && _endDate!.day == now.day;
            _endDateController.text = isEndToday ? 'Today' : "${_endDate!.day}/${_endDate!.month}/${_endDate!.year}";
          }
        } else {
          _endDate = picked;
          _endDateController.text = formatted;
        }
      });
    }
  }

  // Build Type Toggle Button
  Widget _buildTypeToggle(
    String type, {
    IconData? icon,
    Widget Function(Color color)? customIconBuilder,
    required Color activeColor,
  }) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? Colors.grey.shade600;
    final bool isSelected = _selectedType == type;
    final Color iconColor = isSelected ? Colors.white : secondaryTextColor;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          FeedbackService.selectionClick();
          setState(() {
            _selectedType = type;
          });
        },
        child: AspectRatio(
          aspectRatio: 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: isSelected ? activeColor : theme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? activeColor : theme.dividerColor,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 26,
                  height: 26,
                  child: Center(
                    child: customIconBuilder != null
                        ? customIconBuilder(iconColor)
                        : Icon(
                            icon,
                            color: iconColor,
                            size: 26,
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  type,
                  style: TextStyle(
                    color: isSelected ? Colors.white : secondaryTextColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _addMember() {
    if (_members.length >= 100) {
      FeedbackService.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A group can have a maximum of 100 members.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    final text = _memberController.text.trim();
    if (text.isNotEmpty && !_members.contains(text)) {
      FeedbackService.mediumImpact();
      setState(() {
        _members.add(text);
        _memberController.clear();
      });
      _memberFocusNode.requestFocus();
      
      // Scroll to end
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_membersScrollController.hasClients) {
          _membersScrollController.animateTo(
            _membersScrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _removeMember(String member) {
    if (member == 'John Doe (You)' || member.endsWith('(You)')) return;
    FeedbackService.lightImpact();
    setState(() {
      _members.remove(member);
    });
  }

  void _saveGroup() {
    final trimmedName = _groupNameController.text.trim();
    if (trimmedName.isEmpty) {
      FeedbackService.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a group name')),
      );
      return;
    }
    if (_members.length > 100) {
      FeedbackService.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A group can have a maximum of 100 members.')),
      );
      return;
    }
    final safeName = trimmedName.length > 255 ? trimmedName.substring(0, 255) : trimmedName;
    
    final groupsProvider = context.read<GroupsProvider>();
    if (widget.existingGroup != null) {
      final updatedRoles = Map<String, String>.from(widget.existingGroup!.roles);
      for (var m in _members) {
        if (!updatedRoles.containsKey(m)) {
          updatedRoles[m] = 'No role';
        }
      }
      final updatedGroup = widget.existingGroup!.copyWith(
        name: safeName,
        type: _selectedType,
        currency: _selectedCurrency,
        members: _members,
        roles: updatedRoles,
        startDate: _isTripDatesEnabled ? _startDate : null,
        endDate: _isTripDatesEnabled ? _endDate : null,
        avatarColorValue: _avatarColor.toARGB32(),
      );
      groupsProvider.updateGroup(updatedGroup);
      FeedbackService.mediumImpact();
    } else {
      final newGroup = GroupModel(
        id: IdUtils.generateGroupId(safeName),
        name: safeName,
        type: _selectedType,
        currency: _selectedCurrency,
        members: _members,
        roles: { for (var m in _members) m : (m == _members[0] ? 'Admin' : 'No role') },
        createdAt: DateTime.now(),
        startDate: _isTripDatesEnabled ? _startDate : null,
        endDate: _isTripDatesEnabled ? _endDate : null,
        avatarColorValue: _avatarColor.toARGB32(),
      );
      groupsProvider.addGroup(newGroup);
      FeedbackService.heavyImpact();
      try {
        final activityProvider = context.read<ActivityProvider>();
        activityProvider.logActivity(
          newGroup.id,
          'You created the group "${newGroup.name}"',
          type: 'group_created',
          groupName: newGroup.name,
          actorName: 'You',
        );
      } catch (_) {}
    }
    widget.onClose();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: null, // theme-aware
      body: SafeArea(
        bottom: false,
        child: Column(
      children: [
        // Custom Header (clean title; top-left X and top-right Done buttons removed for Create Group flow)
        FadeTransition(
          opacity: _animationController,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.existingGroup != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      onPressed: () {
                        FeedbackService.lightImpact();
                        widget.onClose();
                      },
                    ),
                  ),
                Center(
                  child: Text(
                    widget.existingGroup != null ? 'Edit your group' : 'Create a group',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.existingGroup != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _saveGroup,
                      child: Text(
                        'Done',
                        style: TextStyle(
                          color: _canSave ? AppTheme.brandColor : Colors.grey.shade400,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Body with comfortable scrolling (scrollbar hidden)
        Expanded(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
                  children: [
        // Group Name Section
        _buildStaggeredItem(
          0,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar Box (tap to cycle random Google Contact colors)
              GestureDetector(
                onTap: () {
                  FeedbackService.selectionClick();
                  setState(() {
                    _avatarColor = ColorUtils.getRandomColor();
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _groupName.trim().isEmpty ? Theme.of(context).colorScheme.surfaceContainerHighest : _avatarColor,
                    borderRadius: BorderRadius.circular(14),
                    border: _groupName.trim().isEmpty
                        ? Border.all(color: Theme.of(context).dividerColor, width: 1.5)
                        : null,
                  ),
                  child: Center(
                    child: _groupName.trim().isEmpty
                        ? Icon(Icons.image_outlined, color: Colors.grey.shade400, size: 28)
                        : Text(
                            _groupName.trim().toUpperCase()[0],
                            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Name Input Box
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: TextField(
                    controller: _groupNameController,
                    readOnly: widget.existingGroup?.type == 'Developer',
                    maxLength: 255,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(255),
                    ],
                    buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      hintText: 'Group name',
                      counterText: '',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.brandColor, width: 1.5),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Type Section (hidden options for Developer groups)
        _buildStaggeredItem(
          1,
          widget.existingGroup?.type == 'Developer'
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.brandColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.brandColor.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.code_rounded, color: AppTheme.brandColor, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'This is a developer generated group. Type, members, name, and deadline date are locked.',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.brandColor),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Type', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildTypeToggle(
                    'Trip',
                    customIconBuilder: (color) => HollowAirplaneIcon(
                      color: color,
                      size: 26,
                      strokeWidth: 2.2,
                    ),
                    activeColor: const Color(0xFF2E65F3),
                  ),
                  _buildTypeToggle(
                    'Home',
                    icon: Icons.home_outlined,
                    activeColor: const Color(0xFF65A30D),
                  ),
                  _buildTypeToggle(
                    'Couple',
                    icon: Icons.favorite_border,
                    activeColor: const Color(0xFFDB2777),
                  ),
                  _buildTypeToggle(
                    'Other',
                    icon: Icons.list,
                    activeColor: const Color(0xFFEA580C),
                  ),
                ],
              ),
          ],
        ),
        ),
        const SizedBox(height: 32),

        // Add Trip Dates Section
        _buildStaggeredItem(
          2,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Add trip dates', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Theme.of(context).colorScheme.onSurface)),
            Switch(
              value: _isTripDatesEnabled,
              onChanged: widget.existingGroup?.type == 'Developer'
                  ? null
                  : (value) {
                      FeedbackService.selectionClick();
                      setState(() {
                        _isTripDatesEnabled = value;
                      });
                    },
              activeThumbColor: Colors.white,
              activeTrackColor: AppTheme.brandColor,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
              trackOutlineColor: MaterialStateProperty.all(Colors.transparent),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Splitwise will remind friends to join, add expenses, and settle up.',
          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey.shade400, fontSize: 13),
        ),
        
        // Expandable Date Fields (Slides down smoothly from behind the top text)
        ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: _isTripDatesEnabled
                ? Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: SizedBox(
                      width: double.infinity,
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                                onTap: widget.existingGroup?.type == 'Developer'
                                    ? null
                                    : () {
                                        FeedbackService.lightImpact();
                                        _selectDate(context, true);
                                      },
                                borderRadius: BorderRadius.circular(12),
                                child: IgnorePointer(
                                  child: TextField(
                                    controller: _startDateController,
                                    readOnly: true,
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Theme.of(context).colorScheme.onSurface),
                                    decoration: InputDecoration(
                                      labelText: 'Start',
                                      labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.w500),
                                      floatingLabelBehavior: FloatingLabelBehavior.always,
                                      suffixIcon: Icon(Icons.calendar_today_outlined, color: Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey.shade600, size: 18),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(color: Theme.of(context).dividerColor),
                                      ),
                                      filled: true,
                                      fillColor: Theme.of(context).cardColor,
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(color: Theme.of(context).dividerColor),
                                      ),
                                      focusedBorder: const OutlineInputBorder(
                                        borderRadius: BorderRadius.all(Radius.circular(12)),
                                        borderSide: BorderSide(color: AppTheme.brandColor, width: 1.5),
                                      ),
                                    ),
                                  ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InkWell(
                                onTap: widget.existingGroup?.type == 'Developer'
                                    ? null
                                    : () {
                                        FeedbackService.lightImpact();
                                        _selectDate(context, false);
                                      },
                                borderRadius: BorderRadius.circular(12),
                                child: IgnorePointer(
                                  child: TextField(
                                    controller: _endDateController,
                                    readOnly: true,
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Theme.of(context).colorScheme.onSurface),
                                    decoration: InputDecoration(
                                      labelText: 'End',
                                      labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.w500),
                                      hintText: 'dd/mm/yyyy',
                                      hintStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey.shade400, fontSize: 14),
                                      floatingLabelBehavior: FloatingLabelBehavior.always,
                                      suffixIcon: Icon(Icons.calendar_today_outlined, color: Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey.shade600, size: 18),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(color: Theme.of(context).dividerColor),
                                      ),
                                      filled: true,
                                      fillColor: Theme.of(context).cardColor,
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(color: Theme.of(context).dividerColor),
                                      ),
                                      focusedBorder: const OutlineInputBorder(
                                        borderRadius: BorderRadius.all(Radius.circular(12)),
                                        borderSide: BorderSide(color: AppTheme.brandColor, width: 1.5),
                                      ),
                                    ),
                                  ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ),
            ],
          ),
        ),
        const SizedBox(height: 32),

        // Group members Section (only shown when creating a new group; existing groups manage members via Group Settings)
        if (widget.existingGroup == null) ...[
          _buildStaggeredItem(
            3,
            Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Group members', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Theme.of(context).colorScheme.onSurface)),
                  Text(
                    '${_members.length}/100',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _members.length >= 100 ? Colors.red : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextField(
                        controller: _memberController,
                        focusNode: _memberFocusNode,
                        onSubmitted: (_) => _addMember(),
                        textInputAction: TextInputAction.done,
                        enabled: _members.length < 100,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          hintText: _members.length >= 100 ? 'Member limit reached (100 max)' : 'Add a person by name...',
                          hintStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey.shade400, fontSize: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Theme.of(context).dividerColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Theme.of(context).dividerColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: AppTheme.brandColor, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: _members.length >= 100 ? () {
                      FeedbackService.mediumImpact();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('A group can have a maximum of 100 members.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    } : _addMember,
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).dividerColor),
                        borderRadius: BorderRadius.circular(8),
                        color: _members.length >= 100 
                            ? Theme.of(context).dividerColor.withValues(alpha: 0.3) 
                            : Theme.of(context).cardColor,
                      ),
                      child: Center(
                        child: Text(
                          'Add',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: _members.length >= 100 
                                ? Theme.of(context).disabledColor 
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
        const SizedBox(height: 16),
        // Member Chips (Horizontal Scroll)
        SizedBox(
          height: 40,
          child: ListView.separated(
            controller: _membersScrollController,
            scrollDirection: Axis.horizontal,
            itemCount: _members.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final member = _members[index];
              final isMe = member.endsWith('(You)');
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isMe ? Theme.of(context).colorScheme.onSurface : Theme.of(context).cardColor,
                  border: isMe ? null : Border.all(color: Theme.of(context).dividerColor, width: 1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      member,
                      style: TextStyle(
                        color: isMe
                            ? (Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white)
                            : Theme.of(context).colorScheme.onSurface, 
                        fontSize: 13, 
                        fontWeight: FontWeight.w500
                      ),
                    ),
                    if (!isMe) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _removeMember(member),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close, size: 12, color: Theme.of(context).colorScheme.onSurface),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        ],

        // Currency Section
        _buildStaggeredItem(
          widget.existingGroup != null ? 3 : 4,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Currency', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 12),

              CompositedTransformTarget(
                link: _currencyLayerLink,
                child: GestureDetector(
                  onTap: () {
                    FeedbackService.selectionClick();
                    setState(() {
                      _isCurrencyDropdownOpen = !_isCurrencyDropdownOpen;
                    });
                  },
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border.all(
                        color: _isCurrencyDropdownOpen ? AppTheme.brandColor : Theme.of(context).dividerColor,
                        width: _isCurrencyDropdownOpen ? 1.5 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _selectedCurrency,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Theme.of(context).colorScheme.onSurface),
                        ),
                        AnimatedRotation(
                          turns: _isCurrencyDropdownOpen ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOutCubic,
                          child: Icon(Icons.keyboard_arrow_down, color: Theme.of(context).colorScheme.onSurface, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.existingGroup != null) ...[
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () {
                FeedbackService.heavyImpact();
                _confirmDeleteGroup(context, widget.existingGroup!);
              },
              icon: const Icon(Icons.delete_outline, size: 20),
              label: const Text('Delete group', style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
        SizedBox(height: MediaQuery.paddingOf(context).bottom + 36),
            ],
          ),
        ),
          CompositedTransformFollower(
            link: _currencyLayerLink,
            targetAnchor: Alignment.topCenter,
            followerAnchor: Alignment.bottomCenter,
            showWhenUnlinked: false,
            child: SizedBox(
              width: MediaQuery.of(context).size.width - 48, // Match padding of ListView (24 on each side)
              child: IgnorePointer(
                ignoring: !_isCurrencyDropdownOpen,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0.0,
                    end: _isCurrencyDropdownOpen ? 1.0 : 0.0,
                  ),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: ClipRect(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          heightFactor: value,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border.all(color: Theme.of(context).dividerColor),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 12,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _currencies.map((currency) {
                          final isSelected = _selectedCurrency == currency;
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                FeedbackService.selectionClick();
                                setState(() {
                                  _selectedCurrency = currency;
                                  _isCurrencyDropdownOpen = false;
                                });
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: isSelected ? AppTheme.brandColor.withValues(alpha: 0.05) : Colors.transparent,
                                ),
                                child: Text(
                                  currency,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                    color: isSelected ? AppTheme.brandColor : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ],
),
        ),
      );
  }

  void _confirmDeleteGroup(BuildContext context, GroupModel group) {
    final theme = Theme.of(context);
    FeedbackService.mediumImpact();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: Color(0xFFEF4444),
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Delete group?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to delete "${group.name}"? All expenses and balances in this group will be permanently removed.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        FeedbackService.selectionClick();
                        Navigator.pop(dialogContext);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: theme.dividerColor),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        FeedbackService.heavyImpact();
                        final activityProvider = Provider.of<ActivityProvider>(
                          context,
                          listen: false,
                        );
                        final groupsProvider = Provider.of<GroupsProvider>(
                          context,
                          listen: false,
                        );
                        activityProvider.logActivity(
                          group.id,
                          'You deleted the group "${group.name}"',
                          type: 'group_deleted',
                          groupName: group.name,
                          actorName: 'You',
                        );
                        Navigator.pop(dialogContext);
                        Navigator.of(context).popUntil((route) => route.isFirst);
                        context.go('/groups');
                        groupsProvider.deleteGroup(group.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Group "${group.name}" deleted'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: Colors.black87,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
