import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
      body: const Center(
        child: Text('Groups will appear here.'),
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
