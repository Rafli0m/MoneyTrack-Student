import 'package:flutter/foundation.dart';

/// Lightweight cross-tab synchronization bus so mutations in one tab
/// automatically refresh other already-mounted tabs without redundant polling.
class AppDataBus {
  static final AppDataBus _instance = AppDataBus._internal();
  factory AppDataBus() => _instance;
  AppDataBus._internal();

  final ValueNotifier<int> transactionsVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> categoriesVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> profileVersion = ValueNotifier<int>(0);

  void notifyTransactionsChanged() {
    transactionsVersion.value++;
  }

  void notifyCategoriesChanged() {
    categoriesVersion.value++;
  }

  void notifyProfileChanged() {
    profileVersion.value++;
  }
}
