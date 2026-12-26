import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';

enum UpdateUrgency { none, optional, required }

/// A newer Android build published on the server.
class AppUpdate {
  const AppUpdate({
    required this.versionName,
    required this.buildNumber,
    required this.downloadPath,
    required this.sha256,
    required this.urgency,
  });

  final String versionName;
  final int buildNumber;
  final String downloadPath;
  final String sha256;
  final UpdateUrgency urgency;

  /// Decides what a version check means for the build that is running.
  ///
  /// The latest build is offered when it is newer than the running one, and
  /// it is required when the running build is below the minimum.
  static AppUpdate? fromVersionCheck(
    Map<String, dynamic> json, {
    required int currentBuild,
  }) {
    final latest = json['latest'];
    if (latest is! Map<String, dynamic>) return null;
    final latestBuild = (latest['build_number'] as num?)?.toInt() ?? 0;
    final downloadPath = latest['download_url'] as String?;
    if (latestBuild <= currentBuild || downloadPath == null) return null;
    final minBuild = (json['min_build_number'] as num?)?.toInt() ?? 0;
    return AppUpdate(
      versionName: latest['version_name'] as String? ?? '',
      buildNumber: latestBuild,
      downloadPath: downloadPath,
      sha256: latest['sha256'] as String? ?? '',
      urgency: currentBuild < minBuild
          ? UpdateUrgency.required
          : UpdateUrgency.optional,
    );
  }
}

/// Checks the server for a newer Android build and installs it.
///
/// The app is sideloaded, so Android's own installer does the install; the
/// user confirms it there.
class AppUpdateService {
  AppUpdateService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.baseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  static const _channel = MethodChannel('enshaal_khata/app_update');

  final Dio _dio;

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<AppUpdate?> check() async {
    if (!isSupported) return null;
    final info = await PackageInfo.fromPlatform();
    final currentBuild = int.tryParse(info.buildNumber) ?? 0;
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/app/version/android',
    );
    final data = response.data;
    if (data == null) return null;
    return AppUpdate.fromVersionCheck(data, currentBuild: currentBuild);
  }

  /// Identifies the web build being served, from the version.json that
  /// `flutter build web` writes. A change means a new release is live.
  Future<String?> webBuildStamp() async {
    final url = Uri.base.resolve('/version.json').replace(
      queryParameters: {'t': '${DateTime.now().millisecondsSinceEpoch}'},
    );
    final response = await Dio().getUri<dynamic>(url);
    final data = response.data;
    if (data is! Map) return null;
    return '${data['version']}+${data['build_number']}';
  }

  /// Downloads the build, checks it is the file the server published, and
  /// opens Android's installer. [onProgress] gets 0.0 to 1.0.
  Future<void> downloadAndInstall(
    AppUpdate update, {
    required ValueChanged<double> onProgress,
  }) async {
    final directory =
        Directory('${(await getTemporaryDirectory()).path}/updates');
    if (directory.existsSync()) directory.deleteSync(recursive: true);
    directory.createSync(recursive: true);
    final file = File('${directory.path}/update-${update.buildNumber}.apk');

    await _dio.download(
      update.downloadPath,
      file.path,
      options: Options(receiveTimeout: const Duration(minutes: 10)),
      onReceiveProgress: (received, total) {
        if (total > 0) onProgress(received / total);
      },
    );

    final digest = await sha256.bind(file.openRead()).first;
    if (digest.toString() != update.sha256) {
      file.deleteSync();
      throw const FileSystemException('Downloaded update does not match');
    }
    await _channel.invokeMethod<void>('installApk', {'path': file.path});
  }
}
