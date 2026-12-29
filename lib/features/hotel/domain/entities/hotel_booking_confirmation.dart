class HotelBookingConfirmation {
  const HotelBookingConfirmation({
    required this.id,
    required this.bookingReference,
    required this.hotelId,
    required this.hotelName,
    required this.checkIn,
    required this.checkOut,
    required this.adults,
    required this.children,
    required this.rooms,
    required this.roomName,
    required this.price,
    required this.taxes,
    required this.currency,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.guest,
    required this.additionalGuests,
    this.hotelOrderId,
    this.confirmationNumber,
    this.destination,
    this.createdAt,
  });

  final int id;
  final String bookingReference;
  final String hotelId;
  final String hotelName;
  final String? hotelOrderId;
  final String? confirmationNumber;
  final String checkIn;
  final String checkOut;
  final int adults;
  final int children;
  final int rooms;
  final String? roomName;
  final String? destination;
  final double price;
  final double taxes;
  final String currency;
  final String bookingStatus;
  final String paymentStatus;
  final HotelBookingGuest guest;
  final List<HotelBookingAdditionalGuest> additionalGuests;
  final DateTime? createdAt;

  factory HotelBookingConfirmation.fromJson(Map<String, dynamic> json) {
    dynamic value(String camel, String pascal) => json[camel] ?? json[pascal];
    double number(dynamic raw) =>
        raw is num ? raw.toDouble() : double.tryParse('$raw') ?? 0;
    int integer(dynamic raw) =>
        raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
    final guest = value('guest', 'Guest');
    final guestMap = guest is Map ? Map<String, dynamic>.from(guest) : null;
    final rawAdditionalGuests = value('additionalGuests', 'AdditionalGuests') ??
        guestMap?['additionalGuests'] ??
        guestMap?['AdditionalGuests'];

    return HotelBookingConfirmation(
      id: integer(value('id', 'Id')),
      bookingReference:
          '${value('bookingReference', 'BookingReference') ?? ''}',
      hotelId: '${value('hotelId', 'HotelId') ?? ''}',
      hotelName: '${value('hotelName', 'HotelName') ?? ''}',
      hotelOrderId: value('hotelOrderId', 'HotelOrderId')?.toString(),
      confirmationNumber:
          value('confirmationNumber', 'ConfirmationNumber')?.toString(),
      checkIn: '${value('checkIn', 'CheckIn') ?? ''}',
      checkOut: '${value('checkOut', 'CheckOut') ?? ''}',
      adults: integer(value('adults', 'Adults')),
      children: integer(value('children', 'Children')),
      rooms: integer(value('rooms', 'Rooms')),
      roomName: value('roomName', 'RoomName')?.toString(),
      destination: value('destination', 'Destination')?.toString(),
      price: number(value('price', 'Price')),
      taxes: number(value('taxes', 'Taxes')),
      currency: '${value('currency', 'Currency') ?? 'GBP'}',
      bookingStatus: '${value('bookingStatus', 'BookingStatus') ?? ''}',
      paymentStatus: '${value('paymentStatus', 'PaymentStatus') ?? ''}',
      guest: HotelBookingGuest.fromJson(guestMap ?? const {}),
      additionalGuests: rawAdditionalGuests is List
          ? rawAdditionalGuests
              .whereType<Map>()
              .map(
                (item) => HotelBookingAdditionalGuest.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const [],
      createdAt: DateTime.tryParse(
        '${value('createdAt', 'CreatedAt') ?? ''}',
      ),
    );
  }
}

class HotelBookingAdditionalGuest {
  const HotelBookingAdditionalGuest({
    required this.firstName,
    required this.lastName,
    this.age,
  });

  final String firstName;
  final String lastName;
  final int? age;

  factory HotelBookingAdditionalGuest.fromJson(Map<String, dynamic> json) {
    final rawAge = json['age'] ?? json['Age'];
    return HotelBookingAdditionalGuest(
      firstName: '${json['firstName'] ?? json['FirstName'] ?? ''}',
      lastName: '${json['lastName'] ?? json['LastName'] ?? ''}',
      age: rawAge is num ? rawAge.toInt() : int.tryParse('$rawAge'),
    );
  }
}

class HotelBookingGuest {
  const HotelBookingGuest({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.country,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String country;

  factory HotelBookingGuest.fromJson(Map<String, dynamic> json) {
    String value(String camel, String pascal) =>
        '${json[camel] ?? json[pascal] ?? ''}';

    return HotelBookingGuest(
      firstName: value('firstName', 'FirstName'),
      lastName: value('lastName', 'LastName'),
      email: value('email', 'Email'),
      phone: value('phone', 'Phone'),
      country: value('country', 'Country'),
    );
  }
}
