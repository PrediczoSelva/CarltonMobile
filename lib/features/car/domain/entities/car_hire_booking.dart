class CarHireBooking {
  const CarHireBooking({
    required this.id,
    required this.reference,
    required this.status,
    required this.paymentStatus,
    required this.total,
    required this.currency,
    required this.vehicleName,
    required this.companyName,
    required this.pickupLocation,
    required this.dropoffLocation,
    required this.pickupDate,
    required this.returnDate,
    required this.rentalDays,
    required this.extras,
    required this.bookedAt,
    required this.confirmationNumber,
    required this.pnrReference,
    required this.supplierBookingMessage,
  });

  final int id;
  final String reference;
  final String status;
  final String paymentStatus;
  final double total;
  final String currency;
  final String vehicleName;
  final String companyName;
  final String pickupLocation;
  final String dropoffLocation;
  final DateTime? pickupDate;
  final DateTime? returnDate;
  final int rentalDays;
  final List<String> extras;
  final DateTime? bookedAt;
  final String? confirmationNumber;
  final String? pnrReference;
  final String? supplierBookingMessage;

  factory CarHireBooking.fromJson(Map<String, dynamic> json) {
    dynamic value(String camel, [String? pascal]) =>
        json[camel] ?? (pascal == null ? null : json[pascal]);
    Map<String, dynamic> map(dynamic raw) =>
        raw is Map ? Map<String, dynamic>.from(raw) : const {};
    String text(dynamic raw, [String fallback = '']) =>
        raw == null ? fallback : raw.toString();
    double number(dynamic raw) =>
        raw is num ? raw.toDouble() : double.tryParse('$raw') ?? 0;
    int integer(dynamic raw) =>
        raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
    DateTime? date(dynamic raw) => DateTime.tryParse(raw?.toString() ?? '');
    String location(dynamic raw) {
      if (raw is Map) {
        final item = Map<String, dynamic>.from(raw);
        return text(item['name'] ?? item['city'] ?? item['code']);
      }
      return text(raw);
    }

    final vehicle = map(value('vehicle', 'Vehicle'));
    final company = map(value('company', 'Company'));
    final searchParams = map(value('searchParams', 'SearchParams'));
    final rawExtras = value('extras', 'Extras');
    final extras = rawExtras is List
        ? rawExtras
            .map((item) {
              if (item is Map) {
                final extra = Map<String, dynamic>.from(item);
                return text(extra['name'] ?? extra['Name'] ?? extra['id']);
              }
              return text(item);
            })
            .where((name) => name.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    final pickupDate = date(
      value('pickupDate', 'PickupDate') ??
          value('pickupAt', 'PickupAt') ??
          searchParams['pickupDate'],
    );
    final returnDate = date(
      value('dropoffDate', 'DropoffDate') ??
          value('returnDate', 'ReturnDate') ??
          value('returnAt', 'ReturnAt') ??
          searchParams['returnDate'],
    );
    final daysFromDates = pickupDate != null && returnDate != null
        ? returnDate.difference(pickupDate).inDays.clamp(1, 365)
        : 1;

    return CarHireBooking(
      id: integer(value('bookingId', 'BookingId') ?? value('id', 'Id')),
      reference: text(value('reference', 'Reference') ??
          value('bookingReference', 'BookingReference')),
      status: text(
          value('bookingStatus', 'BookingStatus') ?? value('status', 'Status')),
      paymentStatus: text(value('paymentStatus', 'PaymentStatus')),
      total:
          number(value('total', 'Total') ?? value('totalPrice', 'TotalPrice')),
      currency: text(value('currency', 'Currency'), 'GBP'),
      vehicleName: text(
        vehicle['name'] ?? vehicle['vehicleName'] ?? vehicle['VehicleName'],
        'Car rental',
      ),
      companyName: text(
        vehicle['companyName'] ??
            vehicle['agencyName'] ??
            vehicle['AgencyName'] ??
            company['name'] ??
            company['Name'],
      ),
      pickupLocation: location(
        value('pickupLocation', 'PickupLocation') ??
            searchParams['pickupLocation'],
      ),
      dropoffLocation: location(
        value('dropoffLocation', 'DropoffLocation') ??
            searchParams['dropoffLocation'],
      ),
      pickupDate: pickupDate,
      returnDate: returnDate,
      rentalDays: integer(value('rentalDays', 'RentalDays')) > 0
          ? integer(value('rentalDays', 'RentalDays'))
          : daysFromDates,
      extras: extras,
      bookedAt: date(
          value('bookedAt', 'BookedAt') ?? value('createdAt', 'CreatedAt')),
      confirmationNumber:
          text(value('confirmationNumber', 'ConfirmationNumber')).isEmpty
              ? null
              : text(value('confirmationNumber', 'ConfirmationNumber')),
      pnrReference:
          text(value('amadeusPnrReference', 'AmadeusPnrReference')).isEmpty
              ? null
              : text(value('amadeusPnrReference', 'AmadeusPnrReference')),
      supplierBookingMessage:
          text(value('supplierBookingMessage', 'SupplierBookingMessage'))
                  .isEmpty
              ? null
              : text(value('supplierBookingMessage', 'SupplierBookingMessage')),
    );
  }
}
