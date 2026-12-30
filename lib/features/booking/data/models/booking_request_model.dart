import 'dart:convert';

import '../../domain/entities/passenger.dart';

class BookingRequest {
  BookingRequest({
    required this.flightId,
    required this.passengerNames,
    required this.seatsBooked,
    required this.contactEmail,
    required this.contactPhone,
    required this.bookingClass,
    required this.passengerDetailsJson,
    required this.adultCount,
    required this.childCount,
    required this.infantCount,
    required this.isRoundTrip,
    required this.payWithWallet,
    this.paymentMethod,
    this.paymentMetadataJson,
  });

  final int flightId;
  final String passengerNames;
  final int seatsBooked;
  final String contactEmail;
  final String contactPhone;
  final String bookingClass;
  final String passengerDetailsJson;
  final int adultCount;
  final int childCount;
  final int infantCount;
  final bool isRoundTrip;
  final bool payWithWallet;
  final String? paymentMethod;
  final String? paymentMetadataJson;

  factory BookingRequest.fromPassengers({
    required int flightId,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    String bookingClass = 'Economy',
    bool isRoundTrip = false,
    bool payWithWallet = false,
    String? paymentMethod,
    String? paymentMetadataJson,
  }) {
    final names =
        passengers.map((p) => '${p.firstName} ${p.lastName}').toList();
    final adults = passengers
        .where((p) =>
            (p.passengerType ?? Passenger.adultType) == Passenger.adultType)
        .length;
    final children =
        passengers.where((p) => p.passengerType == Passenger.childType).length;
    final infants =
        passengers.where((p) => p.passengerType == Passenger.infantType).length;
    return BookingRequest(
      flightId: flightId,
      passengerNames: names.join(', '),
      seatsBooked: passengers.length,
      contactEmail: contactEmail,
      contactPhone: contactPhone,
      bookingClass: bookingClass,
      passengerDetailsJson: jsonEncode(
          passengers.map((passenger) => passenger.toJson()).toList()),
      adultCount: adults > 0 ? adults : 1,
      childCount: children,
      infantCount: infants,
      isRoundTrip: isRoundTrip,
      payWithWallet: payWithWallet,
      paymentMethod: paymentMethod,
      paymentMetadataJson: paymentMetadataJson,
    );
  }

  Map<String, dynamic> toJson() => {
        'flightId': flightId,
        'passengerNames': passengerNames,
        'seatsBooked': seatsBooked,
        'bookingClass': bookingClass,
        'passengerDetailsJson': passengerDetailsJson,
        'adultCount': adultCount,
        'childCount': childCount,
        'infantCount': infantCount,
        'isRoundTrip': isRoundTrip,
        'payWithWallet': payWithWallet,
        'contactEmail': contactEmail,
        'contactPhone': contactPhone,
        if (paymentMethod != null) 'paymentMethod': paymentMethod,
        if (paymentMetadataJson != null)
          'paymentMetadataJson': paymentMetadataJson,
      };
}
