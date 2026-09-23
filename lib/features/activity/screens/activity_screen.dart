import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final secondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'No activity to show',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: onSurface,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),
            DashedBorderContainer(
              color: Colors.grey.withValues(alpha: 0.4),
              strokeWidth: 1.5,
              borderRadius: 16.0,
              dashPattern: const [6.0, 4.0],
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
              child: Center(
                child: Text(
                  'No activity to display.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: secondary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
