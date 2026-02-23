import 'package:flutter/services.dart';

class ScreenshotGuard {
  static const _channel = MethodChannel('savely/screenshot');

  static Future<void> enable() async {
    try {
      await _channel.invokeMethod('enable');
    } catch (_) {}
  }

  static Future<void> disable() async {
    try {
      await _channel.invokeMethod('disable');
    } catch (_) {}
  }
}
