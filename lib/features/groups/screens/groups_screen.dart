import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        titleSpacing: 24, // Matches the standard padding
        title: SvgPicture.asset(
          'assets/images/logo-symbol.svg',
          height: 22,
        ),
        actions: [
          _buildActionIcon(Icons.search),
          const SizedBox(width: 12),
          _buildActionIcon(Icons.notifications_none),
          const SizedBox(width: 24),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: Colors.grey.withOpacity(0.2),
            height: 1.0,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You are all settled up!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1F1F1F),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),
            DashedBorderContainer(
              color: Colors.grey.withOpacity(0.4),
              strokeWidth: 1.5,
              borderRadius: 16.0,
              dashPattern: const [6.0, 4.0],
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
              child: const Center(
                child: Text(
                  'No groups yet. Create one to get started!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF6B7280), // Gray-500
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildActionIcon(IconData icon) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
      ),
      child: IconButton(
        icon: Icon(icon, color: const Color(0xFF1F1F1F), size: 24),
        onPressed: () {},
        splashRadius: 22,
      ),
    );
  }
}
