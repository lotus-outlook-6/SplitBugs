import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class CreateGroupScreen extends StatefulWidget {
  final VoidCallback onClose;
  const CreateGroupScreen({super.key, required this.onClose});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _groupNameController = TextEditingController();
  
  // State variables
  String _groupName = '';
  String _selectedType = 'Trip';
  bool _isTripDatesEnabled = false;
  DateTime? _startDate;
  DateTime? _endDate;
  final List<String> _members = ['John Doe (You)'];
  String _selectedCurrency = 'INR (₹)';
  final List<String> _currencies = ['INR (₹)', 'USD (\$)', 'EUR (€)', 'GBP (£)', 'AUD (\$)', 'CAD (\$)'];

  // Colors for dynamic avatar
  final List<Color> _avatarColors = [
    Colors.red.shade400,
    Colors.pink.shade400,
    Colors.purple.shade400,
    Colors.deepPurple.shade400,
    Colors.indigo.shade400,
    Colors.blue.shade400,
    Colors.lightBlue.shade400,
    Colors.cyan.shade400,
    Colors.teal.shade400,
    Colors.green.shade400,
    Colors.lightGreen.shade400,
    Colors.orange.shade400,
    Colors.deepOrange.shade400,
    Colors.brown.shade400,
    Colors.blueGrey.shade400,
  ];

  @override
  void initState() {
    super.initState();
    _groupNameController.addListener(() {
      setState(() {
        _groupName = _groupNameController.text;
      });
    });
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  // Helper to get random color based on string
  Color _getAvatarColor(String name) {
    if (name.isEmpty) return Colors.grey.shade100;
    final int index = name.trim().toUpperCase().codeUnitAt(0) % _avatarColors.length;
    return _avatarColors[index];
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final initialDate = isStart ? (_startDate ?? DateTime.now()) : (_endDate ?? _startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.brandColor, // header background color
              onPrimary: Colors.white, // header text color
              onSurface: Colors.black, // body text color
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && picked.isAfter(_endDate!)) {
            _endDate = picked; // ensure end date isn't before start date
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  // Build Type Toggle Button
  Widget _buildTypeToggle(String type, IconData icon, Color activeColor) {
    final bool isSelected = _selectedType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedType = type;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? activeColor : Colors.grey.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey.shade600,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                type,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey.shade600,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Custom Header
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.1))),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.black),
                onPressed: widget.onClose,
              ),
              const Text(
                'Create a group',
                style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.w600),
              ),
              TextButton(
                onPressed: widget.onClose,
                child: const Text('Done', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ),
        // Scrollable Body
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
        // Group Name Section
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Avatar Box
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _getAvatarColor(_groupName),
                  borderRadius: BorderRadius.circular(16),
                  border: _groupName.isEmpty ? Border.all(color: Colors.grey.withValues(alpha: 0.3), style: BorderStyle.solid) : null,
                ),
                child: Center(
                  child: _groupName.isEmpty
                      ? Icon(Icons.image_outlined, color: Colors.grey.shade400, size: 28)
                      : Text(
                          _groupName.trim().toUpperCase()[0],
                          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            const SizedBox(width: 16),
            // Name Input
            Expanded(
              child: TextField(
                controller: _groupNameController,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(
                  labelText: 'Group name',
                  labelStyle: TextStyle(color: Colors.black),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppTheme.brandColor, width: 2),
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF6366F1), width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),

        // Type Section
        const Text('Type', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F))),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildTypeToggle('Trip', Icons.airplanemode_active, const Color(0xFF2E65F3)),
            _buildTypeToggle('Home', Icons.home_outlined, const Color(0xFF65A30D)),
            _buildTypeToggle('Couple', Icons.favorite_border, const Color(0xFFDB2777)),
            _buildTypeToggle('Other', Icons.list, const Color(0xFFEA580C)),
          ],
        ),
        const SizedBox(height: 32),

        // Add Trip Dates Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Add trip dates', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F))),
            Switch(
              value: _isTripDatesEnabled,
              onChanged: (value) {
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
          style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
        ),
        
        // Expandable Date Fields
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: _isTripDatesEnabled
              ? Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectDate(context, true),
                          child: IgnorePointer( // Prevents keyboard while allowing onTap
                            child: TextField(
                              controller: TextEditingController(
                                text: _startDate != null ? "${_startDate!.day}/${_startDate!.month}/${_startDate!.year}" : '',
                              ),
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: 'Start',
                                labelStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
                                hintText: 'Today',
                                hintStyle: TextStyle(color: Colors.grey.shade400),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                suffixIcon: Icon(Icons.calendar_today_outlined, color: Colors.grey.shade500, size: 20),
                                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade200)),
                                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.brandColor)),
                                isDense: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectDate(context, false),
                          child: IgnorePointer(
                            child: TextField(
                              controller: TextEditingController(
                                text: _endDate != null ? "${_endDate!.day}/${_endDate!.month}/${_endDate!.year}" : '',
                              ),
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: 'End',
                                labelStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
                                hintText: 'dd/mm/yyyy',
                                hintStyle: TextStyle(color: Colors.grey.shade400),
                                floatingLabelBehavior: FloatingLabelBehavior.always,
                                suffixIcon: Icon(Icons.calendar_today_outlined, color: Colors.grey.shade500, size: 20),
                                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade200)),
                                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.brandColor)),
                                isDense: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 32),

        // Group Members Section
        const Text('Group members', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F))),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: TextFormField(
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    hintText: 'Add a person by name...',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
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
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey.shade50,
              ),
              child: const Center(
                child: Text('Add', style: TextStyle(fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Member Chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _members.map((member) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFF6366F1), width: 1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                member,
                style: const TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 32),

        const Text('Currency', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F))),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _selectedCurrency,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black, size: 20),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppTheme.brandColor),
            ),
          ),
          items: _currencies.map((String currency) {
            return DropdownMenuItem<String>(
              value: currency,
              child: Text(currency, style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _selectedCurrency = newValue;
              });
            }
          },
        ),
        const SizedBox(height: 40),
      ],
    ),
    ),
    ]);
  }
}
