import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('com.headlessplayer/volume_keys');

/// Enables or disables hardware volume-button interception on Android.
Future<void> setInterceptVolumeKeys(bool enabled) async {
  if (!Platform.isAndroid) return;
  try {
    await _channel.invokeMethod<void>('setIntercept', enabled);
  } on MissingPluginException {
    // Ignore in widget tests or unsupported embedders.
  } on PlatformException {
    // Ignore transient channel errors.
  }
}

/// Registers a callback invoked when the user presses hardware Volume Up/Down.
void setVolumeKeyHandler(void Function(double delta)? onAdjust) {
  if (!Platform.isAndroid) return;
  if (onAdjust == null) {
    _channel.setMethodCallHandler(null);
    return;
  }
  _channel.setMethodCallHandler((call) async {
    if (call.method == 'adjustVolume') {
      final delta = (call.arguments as num?)?.toDouble();
      if (delta != null) {
        onAdjust(delta);
      }
    }
  });
}
