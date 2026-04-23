class ResultRequest {
  final String userId;
  final String? additionalValue;
  final Map<String, dynamic> deviceData;

  const ResultRequest({
    required this.userId,
    required this.additionalValue,
    required this.deviceData,
  });

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'additional_value': additionalValue,
        'device_data': deviceData,
      };
}
