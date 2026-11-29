import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('com.headlessplayer/permissions');

/// Requests Android 13+ notification permission so the media controls appear in the shade/lock screen.
Future<bool> requestNotificationPermission() async {
  if (!Platform.isAndroid) return true;
  try {
    final granted = await _channel.invokeMethod<bool>('requestNotifications');
    return granted ?? true;
  } on PlatformException {
    return false;
  }
}
