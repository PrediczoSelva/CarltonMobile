import 'package:carlton_leisure_app/features/booking/data/datasources/booking_remote_datasource.dart';
import 'package:carlton_leisure_app/features/booking/data/models/amadeus_verify_response.dart';
import 'package:carlton_leisure_app/features/booking/data/models/booking_model.dart';
import 'package:carlton_leisure_app/features/booking/data/repositories/booking_repository_impl.dart';
import 'package:carlton_leisure_app/features/booking/domain/entities/passenger.dart';
import 'package:carlton_leisure_app/features/flight/domain/entities/flight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('books split legs as provider holds, links them, and returns the lead',
      () async {
    final remote = _SplitBookingRemote();
    final booking = await BookingRepositoryImpl(remote).createSplitBooking(
      flight: _splitFlight(),
      passengers: [
        Passenger(
          firstName: 'Test',
          lastName: 'Passenger',
          dateOfBirth: DateTime(1990, 1, 1),
        ),
      ],
      contactEmail: 'test@example.com',
      contactPhone: '+44123456789',
      contactCountryCode: '+44',
      bookingClass: 'Economy',
      customerTotal: 788.31,
    );

    expect(booking.id, 77);
    expect(remote.verifyCalls, ['amadeus', 'accelya']);
    expect(remote.draftPayload?['flightId'], 0);
    expect(remote.draftPayload?['dataSource'], 'Split');
    expect(remote.amadeusDraftBookingId, 77);
    expect(remote.accelyaDraftBookingId, isNull);
    expect(remote.amadeusDeferred, isTrue);
    expect(remote.accelyaDeferred, isTrue);
    expect(remote.amadeusToken, 'verified-amadeus-offer');
    expect(remote.accelyaToken, 'verified-accelya-offer');
    expect(remote.amadeusGroupId, remote.accelyaGroupId);
    expect(remote.amadeusBookingType, 'SPLIT');
    expect(remote.accelyaBookingType, 'SPLIT');
    expect(remote.linkedLeadId, 77);
    expect(remote.linkedSiblingIds, [78]);
    expect(remote.linkedCustomerTotal, 788.31);
  });

  test('aborts prior holds when a later split provider booking fails',
      () async {
    final remote = _SplitBookingRemote(failAccelyaBook: true);

    await expectLater(
      BookingRepositoryImpl(remote).createSplitBooking(
        flight: _splitFlight(),
        passengers: [
          Passenger(
            firstName: 'Test',
            lastName: 'Passenger',
            dateOfBirth: DateTime(1990, 1, 1),
          ),
        ],
        contactEmail: 'test@example.com',
        contactPhone: '+44123456789',
        contactCountryCode: '+44',
        bookingClass: 'Economy',
        customerTotal: 788.31,
      ),
      throwsA(isA<StateError>()),
    );

    expect(remote.abortedBookingIds, [77]);
  });
}

Flight _splitFlight() => Flight.fromJson({
      'id': 1095016783,
      'DataSource': 'Split',
      'price': 730.0,
      'currency': 'GBP',
      'SplitOfferJson':
          '{"legs":[{"provider":"Amadeus","bookingKey":"amadeus-offer","price":320},{"provider":"Accelya","bookingKey":"accelya-offer","price":410}]}',
    });

BookingModel _booking(int id) => BookingModel(
      id: id,
      pnr: 'TEST$id',
      flight: _splitFlight(),
      passengers: const [],
      contactEmail: 'test@example.com',
      contactPhone: '+44123456789',
      totalPrice: 0,
      currency: 'GBP',
      status: 'Pending',
      bookingDate: DateTime(2026, 1, 1),
    );

class _SplitBookingRemote implements BookingRemoteDatasource {
  _SplitBookingRemote({this.failAccelyaBook = false});

  final bool failAccelyaBook;
  final List<String> verifyCalls = [];
  int? amadeusDraftBookingId;
  int? accelyaDraftBookingId;
  bool? amadeusDeferred;
  bool? accelyaDeferred;
  String? amadeusToken;
  String? accelyaToken;
  String? amadeusGroupId;
  String? accelyaGroupId;
  String? amadeusBookingType;
  String? accelyaBookingType;
  Map<String, dynamic>? draftPayload;
  int? linkedLeadId;
  List<int>? linkedSiblingIds;
  double? linkedCustomerTotal;
  List<int>? abortedBookingIds;

  @override
  Future<BookingModel> saveDraftBooking(Map<String, dynamic> payload) async {
    draftPayload = payload;
    return _booking(77);
  }

  @override
  Future<AmadeusVerifyResponse> amadeusVerify({
    required String amadeusOfferToken,
    required int adultCount,
    required int childCount,
    required int infantCount,
  }) async {
    verifyCalls.add('amadeus');
    return const AmadeusVerifyResponse(
      verifyId: 'amadeus-verify',
      currency: 'GBP',
      priceChanged: false,
      quotedTotal: 320,
      baseFare: 300,
      amadeusOfferToken: 'verified-amadeus-offer',
    );
  }

  @override
  Future<Map<String, dynamic>> accelyaVerify({
    required String accelyaOfferToken,
    required int adultCount,
    required int childCount,
    required int infantCount,
  }) async {
    verifyCalls.add('accelya');
    return {
      'accelyaOfferToken': 'verified-accelya-offer',
      'priceChanged': false,
      'quote': {'total': 410, 'baseFare': 380},
    };
  }

  @override
  Future<BookingModel> amadeusBook({
    required String amadeusOfferToken,
    required String verifyId,
    required String stripePaymentIntentId,
    required double baseFareTotal,
    required List<Map<String, dynamic>> passengers,
    required Map<String, dynamic> contact,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    bool isGuest = false,
    String? paypalOrderId,
    String? paypalCaptureId,
    bool payWithWallet = false,
    int? walletUserId,
    String? barclaycardReference,
    String? barclaycardLast4,
    bool deferCarltonPayment = false,
    String? bookingGroupId,
    String? bookingType,
    String? legLabel,
    int? draftBookingId,
  }) async {
    amadeusDraftBookingId = draftBookingId;
    amadeusDeferred = deferCarltonPayment;
    amadeusToken = amadeusOfferToken;
    amadeusGroupId = bookingGroupId;
    amadeusBookingType = bookingType;
    return _booking(77);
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
    accelyaDraftBookingId = draftBookingId;
    accelyaDeferred = deferCarltonPayment;
    accelyaToken = accelyaOfferToken;
    accelyaGroupId = bookingGroupId;
    accelyaBookingType = bookingType;
    if (failAccelyaBook) throw StateError('Provider booking failed');
    return _booking(78);
  }

  @override
  Future<void> linkSplitBookings({
    required int leadBookingId,
    required List<int> siblingBookingIds,
    required double customerTotal,
    bool isGuest = false,
  }) async {
    linkedLeadId = leadBookingId;
    linkedSiblingIds = siblingBookingIds;
    linkedCustomerTotal = customerTotal;
  }

  @override
  Future<void> abortSplitBookings({
    required List<int> bookingIds,
    required String reason,
    bool isGuest = false,
  }) async {
    abortedBookingIds = bookingIds;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
