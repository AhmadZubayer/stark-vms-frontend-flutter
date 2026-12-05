import 'package:flutter/widgets.dart';

import 'api_client.dart';

class FleetScope extends InheritedWidget {
  const FleetScope({super.key, required this.api, required super.child});
  final ApiClient api;

  static ApiClient of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FleetScope>()!.api;

  @override
  bool updateShouldNotify(FleetScope oldWidget) => oldWidget.api != api;
}
