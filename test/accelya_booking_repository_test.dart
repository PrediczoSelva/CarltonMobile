import 'package:carlton_leisure_app/features/booking/data/datasources/booking_remote_datasource.dart';
import 'package:carlton_leisure_app/features/booking/data/models/booking_model.dart';
import 'package:carlton_leisure_app/features/booking/data/repositories/booking_repository_impl.dart';
import 'package:carlton_leisure_app/features/booking/domain/entities/passenger.dart';
import 'package:carlton_leisure_app/features/flight/domain/entities/flight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('verifies and creates a deferred Accelya booking hold', () async {
    final remote = _AccelyaBookingRemote();
    final repository = BookingRepositoryImpl(remote);

    final booking = await repository.createAccelyaBooking(
      accelyaOfferToken: 'original-offer',
      passengers: [
        Passenger(
          firstName: 'Test',
          lastName: 'Passenger',
          dateOfBirth: DateTime(1990, 1, 2),
        ),
      ],
      contactEmail: 'test@example.com',
      contactPhone: '+44 1234 567890',
      contactCountryCode: '+44',
      bookingClass: 'Economy',
      quotedTotal: 125.50,
      flightSnapshotJson: '{"source":"Accelya"}',
      deferCarltonPayment: true,
    );

    expect(booking.id, 91);
    expect(remote.verifyToken, 'original-offer');
    expect(remote.adultCount, 1);
    expect(remote.bookToken, 'verified-offer');
    expect(remote.bookPassengers, [
      {
        'passengerId': 'T1',
        'ptc': 'ADT',
        'firstName': 'Test',
        'lastName': 'Passenger',
        'birthDate': '1990-01-02',
      },
    ]);
    expect(remote.bookContact, {
      'email': 'test@example.com',
      'phone': '441234567890',
      'countryCode': '+44',
    });
    expect(remote.bookDeferred, isTrue);
    expect(remote.bookQuotedTotal, 125.50);
  });

  test(
      'does not book an Accelya offer when verification reports a price change',
      () async {
    final remote = _AccelyaBookingRemote(priceChanged: true);

    await expectLater(
      BookingRepositoryImpl(remote).createAccelyaBooking(
        accelyaOfferToken: 'original-offer',
        passengers: [
          Passenger(
            firstName: 'Test',
            lastName: 'Passenger',
            dateOfBirth: DateTime(1990, 1, 2),
          ),
        ],
        contactEmail: 'test@example.com',
        contactPhone: '+441234567890',
        contactCountryCode: '+44',
        bookingClass: 'Economy',
        quotedTotal: 125.50,
      ),
      throwsA(isA<Exception>()),
    );

    expect(remote.bookToken, isNull);
  });
}

class _AccelyaBookingRemote implements BookingRemoteDatasource {
  _AccelyaBookingRemote({this.priceChanged = false});

  final bool priceChanged;
  String? verifyToken;
  int? adultCount;
  String? bookToken;
  List<Map<String, dynamic>>? bookPassengers;
  Map<String, dynamic>? bookContact;
  bool? bookDeferred;
  double? bookQuotedTotal;

  @override
  Future<Map<String, dynamic>> accelyaVerify({
    required String accelyaOfferToken,
    required int adultCount,
    required int childCount,
    required int infantCount,
  }) async {
    verifyToken = accelyaOfferToken;
    this.adultCount = adultCount;
    return {
      'accelyaOfferToken': 'verified-offer',
      'priceChanged': priceChanged,
      'quote': {'total': 125.50},
    };
  }

  @override
  Future<BookingModel> accelyaBook({
    required String accelyaOfferToken,
    required List<Map<String, dynamic>> passengers,
    required Map<String, dynamic> contact,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    String? bookingGroupId,
    String? bookingType,
    String? legLabel,
    int? draftBookingId,
    bool deferCarltonPayment = false,
    bool isGuest = false,
  }) async {
    bookToken = accelyaOfferToken;
    bookPassengers = passengers;
    bookContact = contact;
    bookDeferred = deferCarltonPayment;
    bookQuotedTotal = quotedTotal;
    return BookingModel(
      id: 91,
      pnr: 'TEST91',
      flight: Flight.fromJson({'id': 0, 'source': 'Accelya'}),
      passengers: const [],
      contactEmail: 'test@example.com',
      contactPhone: '441234567890',
      totalPrice: quotedTotal,
      currency: 'GBP',
      status: 'PendingTicketing',
      bookingDate: DateTime(2026, 1, 1),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
