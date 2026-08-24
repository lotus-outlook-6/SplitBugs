import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, // Align to left like Groups
        children: [
          const Text(
            'No activity to show',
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
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            child: const Center(
              child: Text(
                'No activity to display.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
      ), // This closes Padding
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    );
  }
}
