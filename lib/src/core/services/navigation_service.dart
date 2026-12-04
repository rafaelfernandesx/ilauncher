import 'package:flutter/widgets.dart';

class NavigationService {
  static final NavigationService _instance = NavigationService._();
  NavigationService._();
  factory NavigationService() => NavigationService._instance;

  final _navigatorKey = GlobalKey<NavigatorState>();
  GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;

  Future<void> navigateTo(String routeName) async {
    await _navigatorKey.currentState?.pushNamed<void>(routeName);
  }
}
