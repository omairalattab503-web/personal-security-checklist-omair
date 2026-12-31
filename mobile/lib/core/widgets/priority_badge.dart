import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/nexaryx_colors.dart';

Color priorityColor(BuildContext context, String priority) {
  final p = NexaryxPalette.of(context);
  return switch (priority.toLowerCase()) {
    'essential' => p.essential,
    'optional' => p.optional,
    'advanced' => p.advanced,
    _ => p.sub,
  };
}

class PriorityBadge extends StatelessWidget {
  const PriorityBadge({
    super.key,
    required this.priority,
    required this.strings,
    this.compact = false,
  });

  final String priority;
  final AppStrings strings;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = priorityColor(context, priority);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        strings.priorityLabel(priority),
        style: TextStyle(
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.2,
        ),
      ),
    );
  }
}
