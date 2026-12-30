import 'dart:convert';

import 'package:carlton_leisure_app/features/booking/data/models/booking_request_model.dart';
import 'package:carlton_leisure_app/features/booking/domain/entities/passenger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds the backend booking payload for a standard multi-city fare', () {
    final request = BookingRequest.fromPassengers(
      flightId: 817,
      passengers: const [
        Passenger(
          firstName: 'Ava',
          lastName: 'Example',
          passengerType: Passenger.adultType,
        ),
        Passenger(
          firstName: 'Leo',
          lastName: 'Example',
          passengerType: Passenger.childType,
        ),
      ],
      contactEmail: 'ava@example.com',
      contactPhone: '+44123456789',
      bookingClass: 'Business',
      paymentMethod: 'card',
      paymentMetadataJson: '{"paymentStatus":"succeeded"}',
    );

    final json = request.toJson();
    final passengerDetails =
        jsonDecode(json['passengerDetailsJson'] as String) as List<dynamic>;

    expect(json['flightId'], 817);
    expect(json['bookingClass'], 'Business');
    expect(json['adultCount'], 1);
    expect(json['childCount'], 1);
    expect(json['infantCount'], 0);
    expect(json['isRoundTrip'], false);
    expect(json['passengerNames'], 'Ava Example, Leo Example');
    expect(passengerDetails, hasLength(2));
    expect(json['paymentMetadataJson'], '{"paymentStatus":"succeeded"}');
  });
}
