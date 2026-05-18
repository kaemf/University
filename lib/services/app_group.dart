import 'dart:io';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

const _channel = MethodChannel('ztu/appgroup');
const _fallback = 'group.ua.edu.ztu.ztuschedule';

/// Resolves the App Group iOS actually provisioned (SideStore rewrites it
/// for free Apple IDs) and points home_widget at it. No-op effect on
/// Android beyond setting the (ignored) group id. Must run in every
/// isolate that talks to home_widget (UI and background).
Future<void> configureWidgetAppGroup() async {
  var group = _fallback;
  if (Platform.isIOS) {
    try {
      final resolved = await _channel.invokeMethod<String>('get');
      if (resolved != null && resolved.isNotEmpty) group = resolved;
    } catch (_) {
      // Channel not wired (e.g. background launch without handler) —
      // fall back to the build-time id.
    }
  }
  await HomeWidget.setAppGroupId(group);
}
