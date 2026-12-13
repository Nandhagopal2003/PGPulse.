import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/features/auth/confirm_logout.dart';
import 'package:pgpulse/features/auth/role_switcher.dart';

class RoleShell extends ConsumerStatefulWidget {
  const RoleShell({
    super.key,
    required this.pages,
    required this.destinations,
    this.selectedIndex,
    this.onSelected,
    this.appBarActions,
  });

  final List<Widget> pages;
  final List<NavigationDestination> destinations;
  final int? selectedIndex;
  final ValueChanged<int>? onSelected;
  final List<Widget>? appBarActions;

  @override
  ConsumerState<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends ConsumerState<RoleShell> {
  int _localIndex = 0;

  int get _index => widget.selectedIndex ?? _localIndex;

  void _select(int value) {
    if (value != _index) {
      HapticFeedback.selectionClick();
    }
    if (widget.onSelected != null) {
      widget.onSelected!(value);
      return;
    }
    setState(() => _localIndex = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: kDebugMode
              ? () => showDemoRoleSwitcher(context, ref)
              : null,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image(
                image: AssetImage('assets/brand/PGPulse_app_icon_512.png'),
                width: 26,
                height: 26,
              ),
              SizedBox(width: 8),
              Text('PGPulse'),
            ],
          ),
        ),
        actions:
            widget.appBarActions ??
            [
              IconButton(
                tooltip: 'Log out',
                onPressed: () => confirmAndLogout(context, ref),
                icon: const Icon(Icons.logout),
              ),
            ],
      ),
      body: IndexedStack(index: _index, children: widget.pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: widget.destinations,
      ),
    );
  }
}
