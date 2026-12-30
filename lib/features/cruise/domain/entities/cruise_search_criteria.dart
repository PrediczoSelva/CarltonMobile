class CruiseSearchCriteria {
  const CruiseSearchCriteria({
    required this.destination,
    required this.departurePort,
    required this.departureMonth,
    required this.duration,
    required this.guests,
    required this.cabinsCount,
    this.search = '',
    this.cruiseLine = '',
    this.cruiseStyle = '',
    this.routeType = '',
  });

  final String destination;
  final String departurePort;
  final String departureMonth;
  final String duration;
  final int guests;
  final int cabinsCount;
  final String search;
  final String cruiseLine;
  final String cruiseStyle;
  final String routeType;
}
