import 'package:flutter/foundation.dart';

/// Controls the root bottom-navigation tab index.
///
/// Prefer [goTo] from nested screens (e.g. Home) instead of pushing tab roots.
class AppTabController extends ChangeNotifier {
  static const int home = 0;
  static const int assets = 1;
  static const int tasks = 2;
  static const int maintenance = 3;
  static const int spending = 4;
  static const int settings = 5;

  int _index = home;

  int get index => _index;

  void goTo(int index) {
    if (index < home || index > settings || index == _index) return;
    _index = index;
    notifyListeners();
  }
}
