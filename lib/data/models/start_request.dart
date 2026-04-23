class StartRequest {
  final String email;
  final String refCode;
  final String countryCode;
  final String langCode;

  const StartRequest({
    required this.email,
    required this.refCode,
    required this.countryCode,
    required this.langCode,
  });

  Map<String, dynamic> toJson() => {
        'email': email,
        'ref_code': refCode,
        'country_code': countryCode,
        'lang_code': langCode,
      };
}
