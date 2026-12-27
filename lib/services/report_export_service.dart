import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Result returned from a report file export/share operation.
class ReportExportResult {
  const ReportExportResult({
    required this.success,
    this.savedPath,
    this.sharedViaSheet = false,
    this.message,
  });

  final bool success;
  final String? savedPath;
  final bool sharedViaSheet;
  final String? message;
}

/// Platform abstraction for sharing/saving generated CSV and Summary Card PNG files.
abstract class ReportExporter {
  Future<ReportExportResult> shareFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
    String? subject,
    String? text,
  });

  Future<ReportExportResult> saveFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
  });

  Future<bool> shareText({
    required String text,
    String? subject,
  });
}

/// MethodChannel-backed exporter using Android FileProvider + Share Intent and iOS UIActivityViewController.
class PlatformReportExporter implements ReportExporter {
  PlatformReportExporter({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.example.zikr/report_export';
  final MethodChannel _channel;

  bool get _supportsNativeChannel =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<ReportExportResult> shareFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
    String? subject,
    String? text,
  }) async {
    if (_supportsNativeChannel) {
      try {
        final ok = await _channel.invokeMethod<bool>('shareFile', {
          'filename': filename,
          'mimeType': mimeType,
          'bytes': bytes,
          'subject': subject,
          'text': text,
        });
        if (ok == true) {
          return const ReportExportResult(success: true, sharedViaSheet: true);
        }
      } catch (_) {
        // Fall through to local file fallback below.
      }
    }

    return saveFile(filename: filename, mimeType: mimeType, bytes: bytes);
  }

  @override
  Future<ReportExportResult> saveFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    if (_supportsNativeChannel) {
      try {
        final saved = await _channel.invokeMethod<String>('saveFile', {
          'filename': filename,
          'mimeType': mimeType,
          'bytes': bytes,
        });
        if (saved != null && saved.isNotEmpty) {
          return ReportExportResult(success: true, savedPath: saved);
        }
      } catch (_) {
        // Fall back to temp directory write if platform call fails.
      }
    }

    if (kIsWeb) {
      return const ReportExportResult(
        success: false,
        message: 'ওয়েবে সরাসরি ফাইল সেভ সমর্থিত নয়, কপি ব্যবহার করুন',
      );
    }

    try {
      final exportDir = Directory(
        '${Directory.systemTemp.path}${Platform.pathSeparator}zikr_exports',
      );
      if (!exportDir.existsSync()) {
        exportDir.createSync(recursive: true);
      }
      final file = File('${exportDir.path}${Platform.pathSeparator}$filename');
      await file.writeAsBytes(bytes, flush: true);
      return ReportExportResult(success: true, savedPath: file.path);
    } catch (e) {
      return ReportExportResult(
        success: false,
        message: e.toString(),
      );
    }
  }

  @override
  Future<bool> shareText({
    required String text,
    String? subject,
  }) async {
    if (!_supportsNativeChannel) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('shareText', {
        'text': text,
        'subject': subject,
      });
      return ok == true;
    } catch (_) {
      return false;
    }
  }
}
