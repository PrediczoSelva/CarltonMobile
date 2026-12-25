class CruiseBookingSummary {
  const CruiseBookingSummary({
    required this.id,
    required this.bookingReference,
    required this.cruiseTitle,
    required this.shipName,
    required this.departurePort,
    required this.selectedDate,
    required this.cabinName,
    required this.status,
    required this.paymentStatus,
    required this.currency,
    required this.totalPrice,
    required this.guestCount,
  });

  final int id;
  final String bookingReference;
  final String cruiseTitle;
  final String shipName;
  final String departurePort;
  final DateTime selectedDate;
  final String cabinName;
  final String status;
  final String paymentStatus;
  final String currency;
  final double totalPrice;
  final int guestCount;

  factory CruiseBookingSummary.fromJson(Map<String, dynamic> json) {
    dynamic value(Map source, String camel, String pascal) =>
        source[camel] ?? source[pascal];
    String stringValue(Map source, String camel, String pascal,
            [String fallback = '']) =>
        value(source, camel, pascal)?.toString() ?? fallback;
    double priceValue(dynamic raw) =>
        raw is num ? raw.toDouble() : double.tryParse('$raw') ?? 0;
    int intValue(dynamic raw) =>
        raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;

    final cruiseValue = json['cruise'] ?? json['Cruise'];
    final cabinValue = json['selectedCabin'] ?? json['SelectedCabin'];
    final guestsValue = json['guests'] ?? json['Guests'];
    final cruise = cruiseValue is Map ? cruiseValue : const <String, dynamic>{};
    final cabin = cabinValue is Map ? cabinValue : const <String, dynamic>{};
    final guests = guestsValue is Map ? guestsValue : const <String, dynamic>{};
    final additionalGuests =
        value(guests, 'additionalGuests', 'AdditionalGuests');
    final dateString = stringValue(json, 'selectedDate', 'SelectedDate');
    final selectedDate = DateTime.tryParse(dateString);
    if (selectedDate == null) {
      throw const FormatException(
          'The cruise booking service returned an invalid sailing date.');
    }
    final guestCount =
        additionalGuests is List ? additionalGuests.length + 1 : 1;
    final cabinName = stringValue(cabin, 'name', 'Name').isNotEmpty
        ? stringValue(cabin, 'name', 'Name')
        : stringValue(cabin, 'categoryCode', 'CategoryCode', 'Cabin');

    return CruiseBookingSummary(
      id: intValue(value(json, 'id', 'Id')),
      bookingReference:
          stringValue(json, 'bookingReference', 'BookingReference'),
      cruiseTitle: stringValue(cruise, 'title', 'Title', 'Cruise booking'),
      shipName: stringValue(cruise, 'shipName', 'ShipName'),
      departurePort: stringValue(cruise, 'departurePort', 'DeparturePort'),
      selectedDate: selectedDate,
      cabinName: cabinName,
      status: stringValue(json, 'status', 'Status', 'Pending'),
      paymentStatus:
          stringValue(json, 'paymentStatus', 'PaymentStatus', 'Pending'),
      currency: stringValue(json, 'currency', 'Currency', 'GBP'),
      totalPrice: priceValue(
        value(json, 'finalPaidAmount', 'FinalPaidAmount') ??
            value(json, 'totalPrice', 'TotalPrice'),
      ),
      guestCount: intValue(value(json, 'adults', 'Adults')) +
                  intValue(value(json, 'children', 'Children')) >
              0
          ? intValue(value(json, 'adults', 'Adults')) +
              intValue(value(json, 'children', 'Children'))
          : guestCount,
    );
  }
}
