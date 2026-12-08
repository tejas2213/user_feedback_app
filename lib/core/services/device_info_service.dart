import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Reads the current device hardware and OS summary for bug report metadata.
class DeviceInfoService {
  DeviceInfoService({DeviceInfoPlugin? deviceInfoPlugin})
      : _deviceInfoPlugin = deviceInfoPlugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfoPlugin;
  String? _cachedSummary;

  Future<String> getDeviceSummary() async {
    if (_cachedSummary != null) {
      return _cachedSummary!;
    }

    try {
      if (kIsWeb) {
        final web = await _deviceInfoPlugin.webBrowserInfo;
        _cachedSummary = '${web.browserName.name} (${web.platform ?? 'Web'})';
        return _cachedSummary!;
      }

      if (Platform.isAndroid) {
        final android = await _deviceInfoPlugin.androidInfo;
        final manufacturer = _capitalize(android.manufacturer);
        final model = android.model;
        final brandModel =
            model.toLowerCase().startsWith(manufacturer.toLowerCase())
                ? model
                : '$manufacturer $model';
        _cachedSummary =
            '$brandModel (Android ${android.version.release}, SDK ${android.version.sdkInt})';
        return _cachedSummary!;
      }

      if (Platform.isIOS) {
        final ios = await _deviceInfoPlugin.iosInfo;
        _cachedSummary =
            '${ios.name} ${ios.utsname.machine} (${ios.systemName} ${ios.systemVersion})';
        return _cachedSummary!;
      }

      if (Platform.isWindows) {
        final windows = await _deviceInfoPlugin.windowsInfo;
        _cachedSummary = '${windows.computerName} (Windows)';
        return _cachedSummary!;
      }
    } catch (_) {
      // Fallback below
    }

    _cachedSummary = Platform.operatingSystem;
    return _cachedSummary!;
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
