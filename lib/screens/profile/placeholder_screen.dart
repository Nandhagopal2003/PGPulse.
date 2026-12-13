import 'package:flutter/material.dart';
import 'package:pgpulse/core/widgets/empty_state.dart';

class ProfilePlaceholderScreen extends StatelessWidget {
  const ProfilePlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: EmptyState(
          icon: Icons.inbox_outlined,
          title: title,
          message: 'This section will be available soon.',
        ),
      ),
    );
  }
}
