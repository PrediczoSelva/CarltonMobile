import 'dart:convert';
import 'dart:math';

import '../../domain/entities/booking.dart';
import '../../domain/entities/passenger.dart';
import '../../domain/entities/schedule_change.dart';
import '../../../flight/domain/entities/flight.dart';
import '../../domain/repositories/booking_repository.dart';
import '../../../../core/utils/country_code_mapper.dart';
import '../models/atlas_verify_response.dart';
import '../models/amadeus_verify_response.dart';
import '../models/travelport_verify_response.dart';
import '../models/e_ticket_models.dart';
import '../datasources/booking_remote_datasource.dart';
import '../models/booking_request_model.dart';

class BookingRepositoryImpl implements BookingRepository {
  BookingRepositoryImpl(this._remoteDatasource);

  final BookingRemoteDatasource _remoteDatasource;

  int _amadeusPassengerType(Passenger p) {
    final type = p.passengerType ?? Passenger.adultType;
    if (type == Passenger.infantType) return 2;
    if (type == Passenger.childType) return 1;
    return 0;
  }

  @override
  Future<Booking> createSplitBooking({
    required Flight flight,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String contactCountryCode,
    required String bookingClass,
    required double customerTotal,
  }) async {
    if (passengers.isEmpty) {
      throw Exception('Add passenger details before booking this split fare.');
    }
    if (contactEmail.trim().isEmpty || contactPhone.trim().isEmpty) {
      throw Exception(
          'Contact email and phone are required to book this split fare.');
    }

    final rawOffer = flight.splitOfferJson;
    if (rawOffer == null || rawOffer.trim().isEmpty) {
      throw Exception(
          'This split fare is missing its provider details. Search again and reselect it.');
    }

    final decoded = jsonDecode(rawOffer);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('This split fare could not be read. Search again.');
    }
    final rawLegs = decoded['legs'] ?? decoded['Legs'];
    if (rawLegs is! List || rawLegs.length < 2) {
      throw Exception(
          'This split fare needs at least two flights. Search again and reselect it.');
    }

    final adultCount =
        passengers.where((p) => _amadeusPassengerType(p) == 0).length;
    final childCount =
        passengers.where((p) => _amadeusPassengerType(p) == 1).length;
    final infantCount =
        passengers.where((p) => _amadeusPassengerType(p) == 2).length;
    final adults = adultCount > 0 ? adultCount : 1;
    final preparedLegs = <_SplitLegHold>[];

    for (var index = 0; index < rawLegs.length; index++) {
      final item = rawLegs[index];
      if (item is! Map<String, dynamic>) {
        throw Exception('Split flight ${index + 1} has invalid details.');
      }

      final provider = _splitString(item, 'provider', 'Provider').toLowerCase();
      final bookingKey = _splitString(item, 'bookingKey', 'BookingKey').trim();
      if (bookingKey.isEmpty) {
        throw Exception(
            'Split flight ${index + 1} is missing its provider fare. Search again.');
      }

      final legFlight = _splitFlightSnapshot(
        parent: flight,
        leg: item,
        provider: provider,
        bookingKey: bookingKey,
      );
      final legPrice = _splitNumber(item['price'] ?? item['Price']) ?? 0;

      if (provider == 'amadeus') {
        final verified = await _remoteDatasource.amadeusVerify(
          amadeusOfferToken: bookingKey,
          adultCount: adults,
          childCount: childCount,
          infantCount: infantCount,
        );
        if (verified.priceChanged) {
          throw Exception(
              'A split flight fare has changed. Search again and review the updated price.');
        }
        if (verified.verifyId.trim().isEmpty) {
          throw Exception(
              'Split flight ${index + 1} could not be verified. Search again.');
        }
        preparedLegs.add(_SplitLegHold(
          provider: provider,
          bookingKey: verified.amadeusOfferToken.isNotEmpty
              ? verified.amadeusOfferToken
              : bookingKey,
          verifyId: verified.verifyId,
          flightSnapshotJson: legFlight,
          quotedTotal:
              verified.quotedTotal > 0 ? verified.quotedTotal : legPrice,
          baseFareTotal: verified.baseFare > 0 ? verified.baseFare : legPrice,
        ));
      } else if (provider == 'accelya') {
        final verified = await _remoteDatasource.accelyaVerify(
          accelyaOfferToken: bookingKey,
          adultCount: adults,
          childCount: childCount,
          infantCount: infantCount,
        );
        if (verified['priceChanged'] == true) {
          throw Exception(
              'A split flight fare has changed. Search again and review the updated price.');
        }
        final quote = verified['quote'];
        final quoteMap =
            quote is Map ? Map<String, dynamic>.from(quote) : const {};
        final verifiedToken =
            verified['accelyaOfferToken'] as String? ?? bookingKey;
        preparedLegs.add(_SplitLegHold(
          provider: provider,
          bookingKey: verifiedToken,
          flightSnapshotJson: legFlight,
          quotedTotal:
              _splitNumber(quoteMap['total'] ?? quoteMap['quotedTotal']) ??
                  legPrice,
          baseFareTotal:
              _splitNumber(quoteMap['baseFare'] ?? quoteMap['providerFare']) ??
                  legPrice,
        ));
      } else {
        throw Exception(
            'Split flights from ${provider.isEmpty ? 'this provider' : provider} are not supported in the mobile app yet.');
      }
      if (preparedLegs.last.quotedTotal <= 0) {
        throw Exception(
            'Split flight ${index + 1} has no valid verified price. Search again.');
      }
    }

    final bookingGroupId = _newSplitId();
    final draft = await _remoteDatasource.saveDraftBooking({
      'draftSessionId': _newSplitId(),
      'flightId': 0,
      'seatsBooked': passengers.length,
      'bookingClass': bookingClass,
      'passengerNames': passengers
          .map((p) => '${p.firstName} ${p.lastName}'.trim())
          .join(', '),
      'passengerDetailsJson': jsonEncode(
          passengers.map((passenger) => passenger.toJson()).toList()),
      'flightSnapshotJson': jsonEncode(flight.toJson()),
      'contactEmail': contactEmail.trim(),
      'contactPhone': contactPhone.trim(),
      'quotedTotal': customerTotal,
      'dataSource': 'Split',
      'bookingGroupId': bookingGroupId,
      'bookingType': 'SPLIT',
      'adultCount': adults,
      'childCount': childCount,
      'infantCount': infantCount,
    });
    if (draft.id <= 0) {
      throw Exception(
          'The booking draft could not be saved. Please try again.');
    }

    final createdBookings = <Booking>[];
    try {
      for (var index = 0; index < preparedLegs.length; index++) {
        final leg = preparedLegs[index];
        final draftBookingId = index == 0 ? draft.id : null;
        final legLabel = 'Flight ${index + 1}';
        final held = leg.provider == 'amadeus'
            ? await _bookSplitAmadeusLeg(
                leg: leg,
                passengers: passengers,
                contactEmail: contactEmail,
                contactPhone: contactPhone,
                bookingClass: bookingClass,
                bookingGroupId: bookingGroupId,
                legLabel: legLabel,
                draftBookingId: draftBookingId,
              )
            : await _bookSplitAccelyaLeg(
                leg: leg,
                passengers: passengers,
                contactEmail: contactEmail,
                contactPhone: contactPhone,
                contactCountryCode: contactCountryCode,
                bookingClass: bookingClass,
                bookingGroupId: bookingGroupId,
                legLabel: legLabel,
                draftBookingId: draftBookingId,
              );
        if (held.id <= 0) {
          throw Exception('$legLabel could not be reserved.');
        }
        createdBookings.add(held);
      }

      final lead = createdBookings.first;
      await _remoteDatasource.linkSplitBookings(
        leadBookingId: lead.id,
        siblingBookingIds:
            createdBookings.skip(1).map((booking) => booking.id).toList(),
        customerTotal: customerTotal,
      );
      return lead;
    } catch (error) {
      if (createdBookings.isNotEmpty) {
        try {
          await _remoteDatasource.abortSplitBookings(
            bookingIds: createdBookings.map((booking) => booking.id).toList(),
            reason: 'A later flight in this split fare could not be booked.',
          );
        } catch (cleanupError) {
          throw Exception(
              '$error Earlier split-flight holds could not be cancelled automatically: $cleanupError');
        }
      }
      rethrow;
    }
  }

  Future<Booking> _bookSplitAmadeusLeg({
    required _SplitLegHold leg,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String bookingClass,
    required String bookingGroupId,
    required String legLabel,
    int? draftBookingId,
  }) async {
    final amadeusPassengers = passengers.map((p) {
      final birthday = p.dateOfBirth != null
          ? '${p.dateOfBirth!.day.toString().padLeft(2, '0')}${_monthAbbrev(p.dateOfBirth!.month)}${p.dateOfBirth!.year.toString().substring(2)}'
          : '';
      return {
        'firstName': p.firstName,
        'lastName': p.lastName,
        'passengerType': _amadeusPassengerType(p),
        'gender': 'M',
        'birthday': birthday,
        if (p.country != null)
          'nationality': CountryCodeMapper.toIsoCodeOrDefault(p.country),
        if (p.passportNumber?.isNotEmpty == true)
          'passportNumber': p.passportNumber,
        if (p.passportExpiry != null)
          'passportExpiry':
              '${p.passportExpiry!.year.toString().padLeft(4, '0')}-${p.passportExpiry!.month.toString().padLeft(2, '0')}-${p.passportExpiry!.day.toString().padLeft(2, '0')}',
      };
    }).toList();

    return _remoteDatasource.amadeusBook(
      amadeusOfferToken: leg.bookingKey,
      verifyId: leg.verifyId ?? '',
      stripePaymentIntentId: '',
      baseFareTotal: leg.baseFareTotal,
      passengers: amadeusPassengers,
      contact: {'email': contactEmail.trim(), 'mobile': contactPhone.trim()},
      bookingClass: bookingClass,
      quotedTotal: leg.quotedTotal,
      flightSnapshotJson: leg.flightSnapshotJson,
      deferCarltonPayment: true,
      bookingGroupId: bookingGroupId,
      bookingType: 'SPLIT',
      legLabel: legLabel,
      draftBookingId: draftBookingId,
    );
  }

  Future<Booking> _bookSplitAccelyaLeg({
    required _SplitLegHold leg,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String contactCountryCode,
    required String bookingClass,
    required String bookingGroupId,
    required String legLabel,
    int? draftBookingId,
  }) async {
    final accelyaPassengers = _accelyaPassengers(
      offerToken: leg.bookingKey,
      passengers: passengers,
    );

    return _remoteDatasource.accelyaBook(
      accelyaOfferToken: leg.bookingKey,
      passengers: accelyaPassengers,
      contact: {
        'email': contactEmail.trim(),
        'phone': contactPhone.replaceAll(RegExp(r'[^0-9]'), ''),
        'countryCode': _accelyaCountryCode(contactCountryCode, contactPhone),
      },
      bookingClass: bookingClass,
      quotedTotal: leg.quotedTotal,
      flightSnapshotJson: leg.flightSnapshotJson,
      bookingGroupId: bookingGroupId,
      bookingType: 'SPLIT',
      legLabel: legLabel,
      draftBookingId: draftBookingId,
      deferCarltonPayment: true,
    );
  }

  Map<String, dynamic> _decodeOfferToken(String token) {
    try {
      final decoded = jsonDecode(token);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } on FormatException {
      return const {};
    }
  }

  String _splitString(Map<String, dynamic> json, String lower, String upper) {
    final value = json[lower] ?? json[upper];
    return value?.toString() ?? '';
  }

  double? _splitNumber(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  String _splitFlightSnapshot({
    required Flight parent,
    required Map<String, dynamic> leg,
    required String provider,
    required String bookingKey,
  }) {
    final flightNumber = _splitString(leg, 'flightNumber', 'FlightNumber');
    final departure = _splitString(leg, 'departure', 'Departure');
    final destination = _splitString(leg, 'destination', 'Destination');
    final departureTime = _splitString(leg, 'departureTime', 'DepartureTime');
    final arrivalTime = _splitString(leg, 'arrivalTime', 'ArrivalTime');
    final price = _splitNumber(leg['price'] ?? leg['Price']) ?? 0;
    final providerOfferId =
        _splitString(leg, 'providerOfferId', 'ProviderOfferId');
    return jsonEncode({
      'id': 0,
      'airline': parent.airline,
      'flightCode': flightNumber,
      'flightNumber': flightNumber,
      'origin': departure,
      'departure': departure,
      'destination': destination,
      'departureTime': departureTime,
      'arrivalTime': arrivalTime,
      'price': price,
      'currency': _splitString(leg, 'currency', 'Currency').isNotEmpty
          ? _splitString(leg, 'currency', 'Currency')
          : parent.currency,
      'source': provider,
      'dataSource': provider,
      'bookingKey': bookingKey,
      'providerOfferId':
          providerOfferId.isNotEmpty ? providerOfferId : bookingKey,
      if (provider == 'amadeus') 'amadeusOfferToken': bookingKey,
      if (provider == 'accelya') 'accelyaOfferToken': bookingKey,
      'itineraryLegs': [
        {
          'direction': 'outbound',
          'departure': departure,
          'destination': destination,
          'departureTime': departureTime,
          'arrivalTime': arrivalTime,
          'flightNumber': flightNumber,
          'provider': provider,
        },
      ],
    });
  }

  String _newSplitId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  String _accelyaCountryCode(String contactCountryCode, String phone) {
    final countryCode = contactCountryCode.trim();
    if (countryCode.startsWith('+')) return countryCode;
    final normalizedPhone = phone.trim().replaceFirst(RegExp(r'^00'), '');
    if (normalizedPhone.contains('-')) {
      final prefix = normalizedPhone.split('-').first.replaceAll(
            RegExp(r'[^0-9]'),
            '',
          );
      if (prefix.isNotEmpty) return '+$prefix';
    }
    return '+44';
  }

  List<Map<String, dynamic>> _accelyaPassengers({
    required String offerToken,
    required List<Passenger> passengers,
  }) {
    final tokenData = _decodeOfferToken(offerToken);
    final tokenPassengers = tokenData['passengers'] is List
        ? (tokenData['passengers'] as List).whereType<Map>().toList()
        : <Map>[];
    final offerId = tokenData['offerId']?.toString() ?? '';
    final ndcVersion = tokenData['ndcVersion']?.toString() ?? '';
    final fallbackPrefix =
        offerId.contains('.') || ndcVersion.startsWith('21') ? 'PAX' : 'T';
    final usedIds = <String>{};

    return passengers.indexed.map((entry) {
      final index = entry.$1;
      final passenger = entry.$2;
      final ptc = switch (_amadeusPassengerType(passenger)) {
        Passenger.childType => 'CHD',
        Passenger.infantType => 'INF',
        _ => 'ADT',
      };
      Map? tokenMatch;
      for (final tokenPassenger in tokenPassengers) {
        final candidateId = tokenPassenger['passengerId']?.toString();
        if (candidateId != null &&
            !usedIds.contains(candidateId) &&
            (tokenPassenger['ptc']?.toString().toUpperCase() ?? 'ADT') == ptc) {
          tokenMatch = tokenPassenger;
          break;
        }
      }

      var fallbackIndex = index + 1;
      while (usedIds.contains('$fallbackPrefix$fallbackIndex')) {
        fallbackIndex++;
      }
      final passengerId = tokenMatch?['passengerId']?.toString() ??
          '$fallbackPrefix$fallbackIndex';
      usedIds.add(passengerId);

      final birthDate = passenger.dateOfBirth;
      if (birthDate == null) {
        throw Exception('Each Accelya passenger needs a date of birth.');
      }
      return {
        'passengerId': passengerId,
        'ptc': ptc,
        'firstName': passenger.firstName,
        'lastName': passenger.lastName,
        'birthDate':
            '${birthDate.year.toString().padLeft(4, '0')}-${birthDate.month.toString().padLeft(2, '0')}-${birthDate.day.toString().padLeft(2, '0')}',
        if (passenger.country != null)
          'nationality':
              CountryCodeMapper.toIsoCodeOrDefault(passenger.country),
      };
    }).toList(growable: false);
  }

  String _travelportPassengerType(Passenger p) {
    final type = p.passengerType ?? Passenger.adultType;
    if (type == Passenger.infantType) return 'INF';
    if (type == Passenger.childType) return 'CHD';
    return 'ADT';
  }

  @override
  Future<Booking> createBooking({
    required int flightId,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    String bookingClass = 'Economy',
    bool isRoundTrip = false,
    bool payWithWallet = false,
    String? paymentMethod,
    String? paymentMetadataJson,
  }) async {
    final request = BookingRequest.fromPassengers(
      flightId: flightId,
      passengers: passengers,
      contactEmail: contactEmail,
      contactPhone: contactPhone,
      bookingClass: bookingClass,
      isRoundTrip: isRoundTrip,
      payWithWallet: payWithWallet,
      paymentMethod: paymentMethod,
      paymentMetadataJson: paymentMetadataJson,
    );
    return _remoteDatasource.createBooking(request);
  }

  @override
  Future<List<Booking>> getUserBookings() {
    return _remoteDatasource.getUserBookings();
  }

  @override
  Future<Booking?> getBookingById(int id) {
    return _remoteDatasource.getBookingById(id);
  }

  @override
  Future<void> cancelBooking(int id) {
    return _remoteDatasource.cancelBooking(id);
  }

  @override
  Future<List<ScheduleChange>> getScheduleChanges() {
    return _remoteDatasource.getScheduleChanges();
  }

  @override
  Future<ScheduleChange?> getScheduleChangeForBooking(int bookingId) {
    return _remoteDatasource.getScheduleChangeForBooking(bookingId);
  }

  @override
  Future<void> acceptScheduleChange(int bookingId) {
    return _remoteDatasource.acceptScheduleChange(bookingId);
  }

  @override
  Future<void> requestRefundForScheduleChange(int bookingId) {
    return _remoteDatasource.requestRefundForScheduleChange(bookingId);
  }

  @override
  Future<AtlasVerifyResponse> atlasVerify({
    required String routingIdentifier,
    required int adultCount,
    required int childCount,
    required int infantCount,
  }) {
    return _remoteDatasource.atlasVerify(
      routingIdentifier: routingIdentifier,
      adultCount: adultCount,
      childCount: childCount,
      infantCount: infantCount,
    );
  }

  @override
  Future<AmadeusVerifyResponse> amadeusVerify({
    required String amadeusOfferToken,
    required int adultCount,
    required int childCount,
    required int infantCount,
  }) {
    return _remoteDatasource.amadeusVerify(
      amadeusOfferToken: amadeusOfferToken,
      adultCount: adultCount,
      childCount: childCount,
      infantCount: infantCount,
    );
  }

  @override
  Future<TravelportVerifyResponse> travelportVerify({
    required String fareKey,
    required int adults,
    required int children,
    required int infants,
  }) {
    return _remoteDatasource.travelportVerify(
      fareKey: fareKey,
      adults: adults,
      children: children,
      infants: infants,
    );
  }

  @override
  Future<Booking> createAtlasBooking({
    required String routingIdentifier,
    required List<Passenger> passengers,
    required String contactName,
    required String contactEmail,
    required String contactPhone,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    String? stripePaymentIntentId,
    bool isGuest = false,
    bool deferCarltonPayment = false,
  }) async {
    final atlasPassengers = passengers.map((p) {
      final nameParts = '${p.firstName} ${p.lastName}'.trim().split(' ');
      final given = nameParts.isNotEmpty ? nameParts.first : '';
      final family = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
      final birthday = p.dateOfBirth != null
          ? '${p.dateOfBirth!.day.toString().padLeft(2, '0')}${p.dateOfBirth!.month.toString().padLeft(2, '0')}${p.dateOfBirth!.year}'
          : '';
      return {
        'name': '$family/$given',
        'passengerType': _amadeusPassengerType(p),
        'gender': 'M',
        'birthday': birthday,
        if (p.country != null)
          'nationality': CountryCodeMapper.toIsoCodeOrDefault(p.country),
      };
    }).toList();

    final verify = await _remoteDatasource.atlasVerify(
      routingIdentifier: routingIdentifier,
      adultCount: passengers.length,
      childCount: 0,
      infantCount: 0,
    );

    return _remoteDatasource.atlasBook(
      sessionId: verify.sessionId,
      routingIdentifier: routingIdentifier,
      passengers: atlasPassengers,
      contact: {
        'name': contactName,
        'email': contactEmail,
        'mobile': contactPhone,
        'address': 'N/A',
        'postcode': '',
      },
      bookingClass: bookingClass,
      quotedTotal: quotedTotal,
      flightSnapshotJson: flightSnapshotJson,
      stripePaymentIntentId: stripePaymentIntentId,
      isGuest: isGuest,
      deferCarltonPayment: deferCarltonPayment,
    );
  }

  @override
  Future<Booking> createAmadeusBooking({
    required String amadeusOfferToken,
    required String verifyId,
    required String stripePaymentIntentId,
    required double baseFareTotal,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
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
  }) async {
    final amadeusPassengers = passengers.map((p) {
      final birthday = p.dateOfBirth != null
          ? '${p.dateOfBirth!.day.toString().padLeft(2, '0')}${_monthAbbrev(p.dateOfBirth!.month)}${p.dateOfBirth!.year.toString().substring(2)}'
          : '';
      return {
        'firstName': p.firstName,
        'lastName': p.lastName,
        'passengerType': _amadeusPassengerType(p),
        'gender': 'M',
        'birthday': birthday,
        if (p.country != null)
          'nationality': CountryCodeMapper.toIsoCodeOrDefault(p.country),
        if (p.passportNumber != null && p.passportNumber!.isNotEmpty)
          'passportNumber': p.passportNumber,
        if (p.passportExpiry != null)
          'passportExpiry':
              '${p.passportExpiry!.year.toString().padLeft(4, '0')}-${p.passportExpiry!.month.toString().padLeft(2, '0')}-${p.passportExpiry!.day.toString().padLeft(2, '0')}',
      };
    }).toList();

    final verify = await _remoteDatasource.amadeusVerify(
      amadeusOfferToken: amadeusOfferToken,
      adultCount: passengers.length,
      childCount: 0,
      infantCount: 0,
    );

    return _remoteDatasource.amadeusBook(
      amadeusOfferToken: amadeusOfferToken,
      verifyId: verify.verifyId,
      stripePaymentIntentId: stripePaymentIntentId,
      baseFareTotal: baseFareTotal,
      passengers: amadeusPassengers,
      contact: {
        'email': contactEmail,
        'mobile': contactPhone,
      },
      bookingClass: bookingClass,
      quotedTotal: quotedTotal,
      flightSnapshotJson: flightSnapshotJson,
      isGuest: isGuest,
      paypalOrderId: paypalOrderId,
      paypalCaptureId: paypalCaptureId,
      payWithWallet: payWithWallet,
      walletUserId: walletUserId,
      barclaycardReference: barclaycardReference,
      barclaycardLast4: barclaycardLast4,
      deferCarltonPayment: deferCarltonPayment,
    );
  }

  @override
  Future<Booking> createAccelyaBooking({
    required String accelyaOfferToken,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String contactCountryCode,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    bool isGuest = false,
    bool deferCarltonPayment = false,
  }) async {
    if (passengers.isEmpty) {
      throw Exception('Add passenger details before booking this flight.');
    }

    final adultCount =
        passengers.where((p) => _amadeusPassengerType(p) == 0).length;
    final childCount =
        passengers.where((p) => _amadeusPassengerType(p) == 1).length;
    final infantCount =
        passengers.where((p) => _amadeusPassengerType(p) == 2).length;
    final verified = await _remoteDatasource.accelyaVerify(
      accelyaOfferToken: accelyaOfferToken,
      adultCount: adultCount,
      childCount: childCount,
      infantCount: infantCount,
    );
    if (verified['priceChanged'] == true) {
      throw Exception(
          'The Accelya fare has changed. Search again and review the updated price.');
    }

    final verifiedToken = verified['accelyaOfferToken'];
    final token = verifiedToken is String && verifiedToken.trim().isNotEmpty
        ? verifiedToken
        : accelyaOfferToken;
    final accelyaPassengers = _accelyaPassengers(
      offerToken: token,
      passengers: passengers,
    );
    return _remoteDatasource.accelyaBook(
      accelyaOfferToken: token,
      passengers: accelyaPassengers,
      contact: {
        'email': contactEmail.trim(),
        'phone': contactPhone.replaceAll(RegExp(r'[^0-9]'), ''),
        'countryCode': _accelyaCountryCode(contactCountryCode, contactPhone),
      },
      bookingClass: bookingClass,
      quotedTotal: quotedTotal,
      flightSnapshotJson: flightSnapshotJson,
      deferCarltonPayment: deferCarltonPayment,
      isGuest: isGuest,
    );
  }

  @override
  Future<Booking> createTravelportBooking({
    required String fareKey,
    required List<String> segmentKeys,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String bookingClass,
    required double quotedTotal,
    double providerBaseFare = 0,
    String? flightSnapshotJson,
    String? stripePaymentIntentId,
    bool isGuest = false,
    bool deferCarltonPayment = false,
  }) async {
    final travelportPassengers = passengers.map((p) {
      return {
        'title': 'Mr',
        'firstName': p.firstName,
        'lastName': p.lastName,
        'dateOfBirth': p.dateOfBirth != null
            ? '${p.dateOfBirth!.year}-${p.dateOfBirth!.month.toString().padLeft(2, '0')}-${p.dateOfBirth!.day.toString().padLeft(2, '0')}'
            : '',
        'passportNumber': p.passportNumber ?? '',
        'nationality': CountryCodeMapper.toIsoCodeOrDefault(p.country),
        'passengerType': _travelportPassengerType(p),
      };
    }).toList();

    final verify = await _remoteDatasource.travelportVerify(
      fareKey: fareKey,
      adults: passengers.length,
      children: 0,
      infants: 0,
    );

    return _remoteDatasource.travelportBook(
      fareKey: verify.fareKey.isNotEmpty ? verify.fareKey : fareKey,
      segmentKeys: segmentKeys,
      passengers: travelportPassengers,
      contact: {
        'phone': contactPhone,
        'email': contactEmail,
      },
      bookingClass: bookingClass,
      quotedTotal: quotedTotal,
      providerBaseFare: providerBaseFare,
      flightSnapshotJson: flightSnapshotJson,
      stripePaymentIntentId: stripePaymentIntentId,
      isGuest: isGuest,
      deferCarltonPayment: deferCarltonPayment,
    );
  }

  @override
  Future<Booking> finalizeBookingPayment({
    required int bookingId,
    required String stripePaymentIntentId,
    String? paymentMetadataJson,
  }) async {
    return _remoteDatasource.finalizeBookingPayment(
      bookingId: bookingId,
      stripePaymentIntentId: stripePaymentIntentId,
      paymentMetadataJson: paymentMetadataJson,
    );
  }

  @override
  Future<ETicketData> getETicketStatus(int bookingId) {
    return _remoteDatasource.getETicketStatus(bookingId);
  }

  @override
  Future<ETicketData> downloadETicket(int bookingId) {
    return _remoteDatasource.downloadETicket(bookingId);
  }

  String _monthAbbrev(int month) {
    const abbr = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];
    return abbr[month - 1];
  }
}

class _SplitLegHold {
  const _SplitLegHold({
    required this.provider,
    required this.bookingKey,
    required this.flightSnapshotJson,
    required this.quotedTotal,
    required this.baseFareTotal,
    this.verifyId,
  });

  final String provider;
  final String bookingKey;
  final String? verifyId;
  final String flightSnapshotJson;
  final double quotedTotal;
  final double baseFareTotal;
}
