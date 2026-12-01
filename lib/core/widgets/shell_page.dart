import 'package:flutter/material.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';

class ShellPage extends StatelessWidget {
  const ShellPage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(icon: icon, title: title, message: message),
    );
  }
}
