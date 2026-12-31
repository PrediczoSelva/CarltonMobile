import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise.dart';
import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise_addon.dart';
import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise_booking_session.dart';
import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise_guest_details.dart';
import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise_sailing_option.dart';
import 'package:carlton_leisure_app/features/cruise/presentation/screens/cruise_booking_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('booking payload includes guest details and selected extras total', () {
    final session = CruiseBookingSession()
      ..cruise = Cruise.fromJson({
        'Id': 'cruise-1',
        'Title': 'Mediterranean Escape',
        'StartingPrice': 100,
      })
      ..cabin = CruiseCabin.fromJson({
        'Id': 'cabin-1',
        'Name': 'Balcony',
        'PricePerPerson': 100,
      })
      ..guests = 2
      ..guestDetails = const CruiseGuestDetails(
        leadTitle: 'Dr',
        leadFirstName: 'Alex',
        leadLastName: 'Taylor',
        email: 'alex@example.com',
        phone: '+44123456789',
        address: '1 Main Street',
        city: 'London',
        postalCode: 'AB1 2CD',
        emergencyContactName: 'Jamie Taylor',
        emergencyContactPhone: '+44987654321',
        additionalGuests: [
          CruiseGuestPassenger(
            title: 'Mstr',
            firstName: 'Sam',
            lastName: 'Taylor',
            nationality: 'British',
            passportNumber: '123456789',
          ),
        ],
        specialRequests: 'Vegetarian meal',
      )
      ..selectedAddons = [
        cruiseAddonCatalog.first,
        cruiseAddonCatalog[1],
      ];

    final payload = cruiseBookingPayload(session);

    expect(session.totalPrice, 366);
    expect(payload['expectedAmount'], 366);
    expect(
      (payload['selectedAddons'] as List)
          .map((addon) => (addon as Map)['id'])
          .toList(),
      ['addon-drink-premium', 'addon-wifi-surf'],
    );
    final guests = payload['guests'] as Map<String, dynamic>;
    expect(guests['leadTitle'], 'Dr');
    expect(guests['address'], '1 Main Street');
    expect(guests['emergencyContactName'], 'Jamie Taylor');
    final additionalGuest =
        (guests['additionalGuests'] as List).single as Map<String, dynamic>;
    expect(additionalGuest['title'], 'Mstr');
    expect(additionalGuest['passportNumber'], '123456789');
    expect(additionalGuest['nationality'], 'British');
    expect(guests['specialRequests'], 'Vegetarian meal');
  });
}
