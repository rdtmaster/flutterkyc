import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logger.dart';
import '../services/upload_service.dart';

enum UploadStatus { pending, uploading, succeeded, failed }

@immutable
class UploadEntry {
  final String key;
  final String url;
  final File file;
  final UploadStatus status;
  final int sent;
  final int total;
  final String? error;

  const UploadEntry({
    required this.key,
    required this.url,
    required this.file,
    this.status = UploadStatus.pending,
    this.sent = 0,
    this.total = 0,
    this.error,
  });

  UploadEntry copyWith({
    UploadStatus? status,
    int? sent,
    int? total,
    String? error,
  }) =>
      UploadEntry(
        key: key,
        url: url,
        file: file,
        status: status ?? this.status,
        sent: sent ?? this.sent,
        total: total ?? this.total,
        error: error,
      );

  double get progress => total <= 0 ? 0 : (sent / total).clamp(0.0, 1.0);
}

class UploadController extends StateNotifier<Map<String, UploadEntry>> {
  final UploadService _service;
  UploadController(this._service) : super({});

  void enqueue(String key, String url, File file) {
    if (state.containsKey(key)) return;
    final m = Map<String, UploadEntry>.from(state);
    m[key] = UploadEntry(key: key, url: url, file: file);
    state = m;
    _run(key);
  }

  Future<void> _run(String key) async {
    _update(key, status: UploadStatus.uploading);
    try {
      final entry = state[key]!;
      await _service.putFile(
        entry.url,
        entry.file,
        onProgress: (sent, total) => _update(key, sent: sent, total: total),
      );
      _update(key, status: UploadStatus.succeeded);
    } catch (e) {
      logE('upload-ctrl', 'failed $key: $e');
      _update(key, status: UploadStatus.failed, error: e.toString());
    }
  }

  void _update(String key, {UploadStatus? status, int? sent, int? total, String? error}) {
    final cur = state[key];
    if (cur == null) return;
    final m = Map<String, UploadEntry>.from(state);
    m[key] = cur.copyWith(status: status, sent: sent, total: total, error: error);
    state = m;
  }

  bool get allDone =>
      state.isNotEmpty &&
      state.values.every((e) => e.status == UploadStatus.succeeded);

  bool get anyFailed =>
      state.values.any((e) => e.status == UploadStatus.failed);

  double get overall {
    if (state.isEmpty) return 0;
    final sum = state.values.fold<double>(0, (a, e) => a + e.progress);
    return sum / state.length;
  }
}

final uploadControllerProvider =
    StateNotifierProvider<UploadController, Map<String, UploadEntry>>((ref) {
  return UploadController(ref.read(uploadServiceProvider));
});
