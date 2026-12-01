import 'package:flutter/material.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/data/models/enums.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});

  factory StatusChip.bed(BedStatus status) {
    return StatusChip(label: status.label, color: _colorFor(status));
  }

  final String label;
  final Color color;

  static Color _colorFor(BedStatus status) {
    return switch (status) {
      BedStatus.paid => AppColors.paid,
      BedStatus.due => AppColors.due,
      BedStatus.notice => AppColors.notice,
      BedStatus.vacant => AppColors.vacant,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
