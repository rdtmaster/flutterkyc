import 'package:dio/dio.dart';

import '../core/constants.dart';

Dio buildApiDio() {
  return Dio(BaseOptions(
    baseUrl: K.baseUrl,
    connectTimeout: const Duration(seconds: K.startTimeoutSeconds),
    sendTimeout: const Duration(seconds: K.startTimeoutSeconds),
    receiveTimeout: const Duration(seconds: K.startTimeoutSeconds),
    contentType: 'application/json',
    responseType: ResponseType.json,
    validateStatus: (s) => s != null && s >= 200 && s < 300,
  ));
}

Dio buildUploadDio() {
  return Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(minutes: 5),
    receiveTimeout: const Duration(minutes: 5),
    validateStatus: (s) => s != null && s >= 200 && s < 300,
  ));
}
