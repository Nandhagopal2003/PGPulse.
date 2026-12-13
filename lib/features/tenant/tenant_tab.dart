import 'package:flutter_riverpod/flutter_riverpod.dart';

final tenantTabProvider = NotifierProvider<TenantTabNotifier, int>(
  TenantTabNotifier.new,
);

final exploreAreaProvider = NotifierProvider<ExploreAreaNotifier, String?>(
  ExploreAreaNotifier.new,
);

class TenantTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

class ExploreAreaNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? area) => state = area;
}
