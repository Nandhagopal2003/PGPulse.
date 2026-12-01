import 'package:flutter_riverpod/flutter_riverpod.dart';

final tenantTabProvider = NotifierProvider<TenantTabNotifier, int>(
  TenantTabNotifier.new,
);

class TenantTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}
