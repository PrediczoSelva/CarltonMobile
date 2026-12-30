class AmadeusVerifyResponse {
  const AmadeusVerifyResponse({
    required this.verifyId,
    required this.currency,
    required this.priceChanged,
    required this.quotedTotal,
    required this.baseFare,
    required this.amadeusOfferToken,
  });

  factory AmadeusVerifyResponse.fromJson(Map<String, dynamic> json) {
    final quote = json['quote'] as Map<String, dynamic>? ?? {};
    final total = quote['total'] ?? quote['quotedTotal'] ?? 0;
    final baseFare = quote['baseFare'] ?? quote['providerFare'] ?? total;
    double asDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    return AmadeusVerifyResponse(
      verifyId: json['verifyId'] as String? ?? '',
      currency: json['currency'] as String? ?? 'GBP',
      priceChanged: json['priceChanged'] as bool? ?? false,
      quotedTotal: asDouble(total),
      baseFare: asDouble(baseFare),
      amadeusOfferToken: json['amadeusOfferToken'] as String? ?? '',
    );
  }

  final String verifyId;
  final String currency;
  final bool priceChanged;
  final double quotedTotal;
  final double baseFare;
  final String amadeusOfferToken;
}
