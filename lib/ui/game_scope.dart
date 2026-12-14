import 'package:flutter/widgets.dart';

import '../services/match_controller.dart';

class GameScope extends InheritedNotifier<MatchController> {
  const GameScope({
    super.key,
    required MatchController controller,
    required super.child,
  }) : super(notifier: controller);

  static MatchController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GameScope>();
    assert(scope != null, 'GameScope tidak ditemukan di atas widget ini');
    return scope!.notifier!;
  }
}
