import 'package:flutter/foundation.dart';

class AppStateService {
  static final AppStateService _instance = AppStateService._internal();
  factory AppStateService() => _instance;
  AppStateService._internal();

  final ValueNotifier<String> selectedTimezone =
      ValueNotifier<String>('Asia/Jakarta');
}
