import 'package:flutter/services.dart';

class DndService {
  static const MethodChannel _channel = MethodChannel('focus_mode/dnd');

  /// Returns true if the app already has DND permission
  static Future<bool> hasPermission() async {
    try {
      final res = await _channel.invokeMethod('hasDndPermission');
      return res == true;
    } catch (e) {
      return false;
    }
  }

  /// Attempts to enable DND. If permission isn't granted, this opens settings and returns false.
  /// Returns true if DND was successfully enabled.
  static Future<bool> enableDnd() async {
    try {
      final res = await _channel.invokeMethod('enableDnd');
      return res == true;
    } catch (e) {
      return false;
    }
  }

  /// Disables DND (restores notifications). Returns true if successful.
  static Future<bool> disableDnd() async {
    try {
      final res = await _channel.invokeMethod('disableDnd');
      return res == true;
    } catch (e) {
      return false;
    }
  }
}
