  void _showInviteMemberDialog(BuildContext context, GroupModel group, GroupsProvider groupsProvider, String memberName) {
    String selectedRole = group.roles[memberName] ?? 'Viewer';
    final TextEditingController emailController = TextEditingController();
    String? emailError;
    bool isRoleDropdownOpen = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final bool hasEmail = emailController.text.trim().isNotEmpty;
            return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Invite Member',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Email Address',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailController,
                  onChanged: (value) {
                    setState(() {
                      emailError = null; // Clear error on typing
                    });
                  },
                  decoration: InputDecoration(
                    hintText: "Friend's email",
                    errorText: emailError,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Role',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      isRoleDropdownOpen = !isRoleDropdownOpen;
                    });
                  },
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: isRoleDropdownOpen ? const Color(0xFF6366F1) : Colors.grey.withValues(alpha: 0.2),
                        width: isRoleDropdownOpen ? 1.5 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          selectedRole == 'Editor' 
                              ? 'Editor (Can add expenses)' 
                              : selectedRole == 'Admin' 
                                  ? 'Admin (Full access)' 
                                  : 'Viewer (Read-only)',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Color(0xFF1F1F1F)),
                        ),
                        AnimatedRotation(
                          turns: isRoleDropdownOpen ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOutCubic,
                          child: const Icon(Icons.keyboard_arrow_down, color: null, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
                ClipRect(
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOutCubic,
                    alignment: Alignment.topCenter,
                    child: isRoleDropdownOpen
                        ? Container(
                            margin: const EdgeInsets.only(top: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: ['Editor', 'Admin', 'Viewer'].map((role) {
                                  final isSelected = selectedRole == role;
                                  final roleText = role == 'Editor' 
                                      ? 'Editor (Can add expenses)' 
                                      : role == 'Admin' 
                                          ? 'Admin (Full access)' 
                                          : 'Viewer (Read-only)';
                                  return Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          selectedRole = role;
                                          isRoleDropdownOpen = false;
                                        });
                                      },
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                        decoration: BoxDecoration(
                                          color: isSelected ? const Color(0xFF6366F1).withValues(alpha: 0.05) : Colors.transparent,
                                          border: Border(
                                            bottom: BorderSide(
                                              color: role != 'Viewer' ? Colors.grey.withValues(alpha: 0.1) : Colors.transparent,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              roleText,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                                color: isSelected ? const Color(0xFF6366F1) : null,
                                              ),
                                            ),
                                            if (isSelected)
                                              const Icon(Icons.check, color: const Color(0xFF6366F1), size: 18),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          )
                        : const SizedBox(width: double.infinity, height: 0),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        final updatedMembers = List<String>.from(group.members)..remove(memberName);
                        final updatedRoles = Map<String, String>.from(group.roles)..remove(memberName);
                        groupsProvider.updateGroup(group.copyWith(members: updatedMembers, roles: updatedRoles));
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        color: Colors.transparent,
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 20),
                            const SizedBox(width: 4),
                            const Text('Remove', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            if (hasEmail) {
                              final email = emailController.text.trim();
                              final bool isValid = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
                              if (!isValid) {
                                setState(() {
                                  emailError = 'Please enter a valid email address';
                                });
                                return;
                              }
                            }
                            
                            final updatedRoles = Map<String, String>.from(group.roles);
                            updatedRoles[memberName] = selectedRole;
                            groupsProvider.updateGroup(group.copyWith(roles: updatedRoles));
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6366F1), // Purple-blue button color from mockup
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            elevation: 0,
                          ),
                          child: Text(hasEmail ? 'Send Invite' : 'Save'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
            );
          },
        );
      },
    );
  }
