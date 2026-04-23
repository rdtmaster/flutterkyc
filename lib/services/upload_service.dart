import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logger.dart';
import '../data/api_client.dart';

final uploadServiceProvider = Provider<UploadService>((ref) {
  return UploadService(buildUploadDio());
});

class UploadService {
  final Dio _dio;
  UploadService(this._dio);

  Future<void> putFile(
    String url,
    File file, {
    void Function(int sent, int total)? onProgress,
    String contentType = 'application/octet-stream',
  }) async {
    final length = await file.length();
    final delays = const [Duration(seconds: 1), Duration(seconds: 2), Duration(seconds: 4)];
    Object? lastErr;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _dio.put(
          url,
          data: file.openRead(),
          options: Options(
            headers: {
              Headers.contentLengthHeader: length,
              Headers.contentTypeHeader: contentType,
            },
          ),
          onSendProgress: onProgress,
        );
        return;
      } catch (e) {
        lastErr = e;
        logE('upload', 'attempt ${attempt + 1} failed for $url: $e');
        if (attempt < 2) await Future.delayed(delays[attempt]);
      }
    }
    throw Exception('upload failed after 3 attempts: $lastErr');
  }
}
