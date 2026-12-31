class PopularFlightRoute {
  const PopularFlightRoute({
    required this.origin,
    required this.destination,
    required this.searchCount,
  });

  factory PopularFlightRoute.fromJson(Map<String, dynamic> json) {
    final origin = json['origin'];
    final destination = json['destination'];
    final rawSearchCount = json['searchCount'];
    final searchCount = rawSearchCount ?? 0;

    if (origin is! String ||
        origin.trim().isEmpty ||
        destination is! String ||
        destination.trim().isEmpty ||
        searchCount is! num ||
        searchCount < 0) {
      throw const FormatException('Popular route data is invalid.');
    }

    return PopularFlightRoute(
      origin: origin.trim(),
      destination: destination.trim(),
      searchCount: searchCount.toInt(),
    );
  }

  final String origin;
  final String destination;
  final int searchCount;
}
