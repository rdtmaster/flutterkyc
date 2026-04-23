import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import 'api_client.dart';
import 'models/result_request.dart';
import 'models/start_request.dart';
import 'models/start_response.dart';

final kycRepositoryProvider = Provider<KycRepository>((ref) {
  return KycRepository(buildApiDio());
});

class KycRepository {
  final Dio _dio;
  KycRepository(this._dio);

  Future<StartResponse> start(StartRequest req) async {
    final r = await _dio.post(K.startPath, data: req.toJson());
    final data = r.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('start response not a JSON object');
    }
    return StartResponse.parse(data);
  }

  Future<void> sendResult(ResultRequest req) async {
    await _dio.post(K.resultPath, data: req.toJson());
  }
}
