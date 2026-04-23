class StartResponse {
  final String userId;
  final String doc1Name;
  final String doc2Name;
  final String frontCaptureMsg;
  final String backCaptureMsg;
  final String additionalField;
  final List<String> livenessColors;
  final Map<String, String> uplUrls;

  const StartResponse({
    required this.userId,
    required this.doc1Name,
    required this.doc2Name,
    required this.frontCaptureMsg,
    required this.backCaptureMsg,
    required this.additionalField,
    required this.livenessColors,
    required this.uplUrls,
  });

  static StartResponse parse(Map<String, dynamic> json) {
    final userId = json['user_id'];
    final colorsRaw = json['liveness_colors'];
    final urlsRaw = json['upl_urls'];
    if (userId is! String || userId.isEmpty) {
      throw const FormatException('missing user_id');
    }
    if (colorsRaw is! List || colorsRaw.length != 6) {
      throw const FormatException('invalid liveness_colors');
    }
    if (urlsRaw is! Map) {
      throw const FormatException('invalid upl_urls');
    }
    final urls = <String, String>{};
    for (final k in const ['front','back','docvid','selfvid','c1','c2','c3','c4','c5','c6','c7']) {
      final v = urlsRaw[k];
      if (v is! String || v.isEmpty) {
        throw FormatException('missing upl_urls.$k');
      }
      urls[k] = v;
    }
    return StartResponse(
      userId: userId,
      doc1Name: (json['doc1_name'] as String?) ?? '',
      doc2Name: (json['doc2_name'] as String?) ?? '',
      frontCaptureMsg: (json['front_capture_msg'] as String?) ?? '',
      backCaptureMsg: (json['back_capture_msg'] as String?) ?? '',
      additionalField: (json['additional_field'] as String?) ?? '',
      livenessColors: colorsRaw.map((e) => e.toString()).toList(),
      uplUrls: urls,
    );
  }
}
