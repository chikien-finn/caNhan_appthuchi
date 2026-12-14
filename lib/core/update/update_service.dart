import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class UpdateInfo {
  final String version;
  final int buildNumber;
  final String apkUrl;
  final String notes;

  const UpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.apkUrl,
    required this.notes,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> json) {
    return UpdateInfo(
      version: (json['version'] as String?) ?? '',
      buildNumber: (json['buildNumber'] as num?)?.toInt() ?? 0,
      apkUrl: (json['apkUrl'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
    );
  }
}

class UpdateCheckResult {
  final UpdateInfo? availableUpdate;
  final String currentVersion;
  final int currentBuildNumber;
  final String? errorMessage;

  const UpdateCheckResult({
    this.availableUpdate,
    required this.currentVersion,
    required this.currentBuildNumber,
    this.errorMessage,
  });
}

class UpdateService {
  UpdateService._();

  static const String latestVersionJsonUrl =
      'https://github.com/chikien-finn/caNhan_appthuchi/releases/latest/download/version.json';

  static Future<UpdateCheckResult> checkForUpdate() async {
    final pkg = await PackageInfo.fromPlatform();
    final currentVersion = pkg.version;
    final currentBuild = int.tryParse(pkg.buildNumber) ?? 1;

    if (kIsWeb || !Platform.isAndroid) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
      );
    }

    try {
      final resp = await http
          .get(
            Uri.parse(latestVersionJsonUrl),
            headers: const {'Cache-Control': 'no-cache'},
          )
          .timeout(const Duration(seconds: 8));

      if (resp.statusCode == 404) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuildNumber: currentBuild,
        );
      }
      if (resp.statusCode != 200) {
        return UpdateCheckResult(
          currentVersion: currentVersion,
          currentBuildNumber: currentBuild,
          errorMessage: 'Không kiểm tra được bản mới (HTTP ${resp.statusCode})',
        );
      }

      final bodyText = utf8.decode(resp.bodyBytes).replaceFirst('\uFEFF', '').trim();
      final jsonMap = jsonDecode(bodyText) as Map<String, dynamic>;
      final info = UpdateInfo.fromJson(jsonMap);

      if (info.buildNumber > currentBuild && info.apkUrl.isNotEmpty) {
        return UpdateCheckResult(
          availableUpdate: info,
          currentVersion: currentVersion,
          currentBuildNumber: currentBuild,
        );
      }

      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
      );
    } catch (e) {
      return UpdateCheckResult(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuild,
        errorMessage: 'Lỗi mạng khi kiểm tra cập nhật: $e',
      );
    }
  }

  static Future<String?> downloadAndInstall(
    UpdateInfo info, {
    required void Function(double progress) onProgress,
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      return 'Chỉ hỗ trợ cài đặt APK trên Android';
    }

    final client = http.Client();
    IOSink? sink;
    try {
      final req = http.Request('GET', Uri.parse(info.apkUrl));
      final streamed = await client.send(req);
      if (streamed.statusCode != 200) {
        return 'Tải APK thất bại (HTTP ${streamed.statusCode})';
      }

      final tempDir = await getTemporaryDirectory();
      final apkFile = File(
        p.join(tempDir.path, 'SoThuChi-update-${info.buildNumber}.apk'),
      );
      if (await apkFile.exists()) {
        await apkFile.delete();
      }

      final totalBytes = streamed.contentLength ?? 0;
      int received = 0;
      sink = apkFile.openWrite();

      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (totalBytes > 0) {
          onProgress((received / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;

      onProgress(1.0);
      final openResult = await OpenFilex.open(
        apkFile.path,
        type: 'application/vnd.android.package-archive',
      );
      if (openResult.type != ResultType.done) {
        return 'Không mở được trình cài đặt: ${openResult.message}';
      }
      return null;
    } catch (e) {
      return 'Lỗi khi tải bản cập nhật: $e';
    } finally {
      await sink?.close();
      client.close();
    }
  }
}
