import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../di/injection.dart';

/// Device Utilities
class DeviceUtils {
  DeviceUtils._();

  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  static const Uuid _uuid = Uuid();
  static const String _deviceIdKey = 'device_id';
  static const String _deviceNameKey = 'device_name';

  /// Get unique device ID
  ///
  /// Android has no per-install identifier in device_info_plus (its `id` is
  /// the OS build ID, shared by every phone on the same firmware), so Android,
  /// web and desktop use a UUID kept in preferences.
  static Future<String> getDeviceId() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        final iosInfo = await _deviceInfo.iosInfo;
        final vendorId = iosInfo.identifierForVendor;
        if (vendorId != null && vendorId.isNotEmpty) {
          return vendorId;
        }
      } catch (_) {
        // Fall through to the stored UUID.
      }
    }

    final prefs = getIt<SharedPreferences>();
    var deviceId = prefs.getString(_deviceIdKey);
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = kIsWeb ? 'web_${_uuid.v4()}' : _uuid.v4();
      await prefs.setString(_deviceIdKey, deviceId);
    }
    return deviceId;
  }

  /// Get device name
  static Future<String> getDeviceName() async {
    // Web platform
    if (kIsWeb) {
      final prefs = getIt<SharedPreferences>();
      String? deviceName = prefs.getString(_deviceNameKey);
      if (deviceName == null || deviceName.isEmpty) {
        deviceName = 'Web Browser';
        await prefs.setString(_deviceNameKey, deviceName);
      }
      return deviceName;
    }

    // Mobile/Desktop platforms
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await _deviceInfo.androidInfo;
        return '${androidInfo.manufacturer} ${androidInfo.model}';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return iosInfo.name;
      } else {
        // For other platforms, use stored name or default
        final prefs = getIt<SharedPreferences>();
        String? deviceName = prefs.getString(_deviceNameKey);
        if (deviceName == null || deviceName.isEmpty) {
          deviceName = _getPlatformName();
          await prefs.setString(_deviceNameKey, deviceName);
        }
        return deviceName;
      }
    } catch (e) {
      // Fallback: use platform name
      return _getPlatformName();
    }
  }

  /// Get platform name
  static String _getPlatformName() {
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return 'Windows Device';
    } else if (defaultTargetPlatform == TargetPlatform.macOS) {
      return 'macOS Device';
    } else if (defaultTargetPlatform == TargetPlatform.linux) {
      return 'Linux Device';
    } else {
      return 'Unknown Device';
    }
  }

  /// Get device type
  static String getDeviceType() {
    if (kIsWeb) {
      return 'web';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'android';
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ios';
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      return 'windows';
    } else if (defaultTargetPlatform == TargetPlatform.macOS) {
      return 'macos';
    } else if (defaultTargetPlatform == TargetPlatform.linux) {
      return 'linux';
    } else {
      return 'unknown';
    }
  }

  /// Get app version
  static Future<String> getAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.version;
  }

  /// Get app build number
  static Future<String> getAppBuildNumber() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.buildNumber;
  }

  /// Get package name
  static Future<String> getPackageName() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.packageName;
  }
}
