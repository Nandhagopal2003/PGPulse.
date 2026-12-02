import 'package:flutter/material.dart';
import 'package:pgpulse/core/theme/app_colors.dart';

class LimitedAccessNote extends StatelessWidget {
  const LimitedAccessNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF92400E), width: 1.4),
      ),
      child: const Text(
        'Demo-only Warden access · local records only. Not secure authorization.\n'
        'செயல்விளக்க அணுகல் · இந்தச் சாதனத்தில் மட்டும்',
        style: TextStyle(
          color: Color(0xFF1C1403),
          fontSize: 18,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      ),
    );
  }
}

class WardenButton extends StatelessWidget {
  const WardenButton({
    super.key,
    required this.english,
    required this.tamil,
    required this.onPressed,
    this.icon,
    this.filled = true,
  });

  final String english;
  final String tamil;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      children: [
        if (icon != null) ...[Icon(icon, size: 28), const SizedBox(width: 12)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                english,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(tamil, style: const TextStyle(fontSize: 16, height: 1.2)),
            ],
          ),
        ),
      ],
    );
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(84)),
      alignment: Alignment.centerLeft,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
    if (!filled) {
      return OutlinedButton(
        style: style.copyWith(
          foregroundColor: const WidgetStatePropertyAll(AppColors.text),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.text, width: 1.6),
          ),
        ),
        onPressed: onPressed,
        child: child,
      );
    }
    return FilledButton(style: style, onPressed: onPressed, child: child);
  }
}
