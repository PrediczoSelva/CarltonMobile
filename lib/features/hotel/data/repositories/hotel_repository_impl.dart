import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/hotel.dart';
import '../../domain/entities/hotel_booking_confirmation.dart';
import '../../domain/entities/hotel_search_criteria.dart';
import 'hotel_repository.dart';

class HotelRepositoryImpl implements HotelRepository {
  HotelRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;
  static final _dateFormat = DateFormat('yyyy-MM-dd');

  @override
  Future<List<HotelBookingConfirmation>> getMyBookings() async {
    try {
      final response = await _getMyBookingsResponse();
      if (response.data is! List) {
        throw const FormatException(
          'The hotel booking service returned an unexpected response.',
        );
      }

      return (response.data as List).map((item) {
        if (item is! Map) {
          throw const FormatException(
            'The hotel booking service returned an invalid booking.',
          );
        }
        return HotelBookingConfirmation.fromJson(
          Map<String, dynamic>.from(item),
        );
      }).toList(growable: false);
    } on DioException catch (error) {
      throw Exception(
          _apiErrorMessage(error, 'Unable to load hotel bookings.'));
    }
  }

  Future<Response<dynamic>> _getMyBookingsResponse() async {
    try {
      return await _apiClient.get<dynamic>('/hotels/bookings/my');
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;

      await _apiClient.post<dynamic>('/Auth/refresh');
      return _apiClient.get<dynamic>('/hotels/bookings/my');
    }
  }

  @override
  Future<List<Hotel>> searchHotels(
    HotelSearchCriteria criteria, {
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _apiClient.get<dynamic>(
        '/hotels/search',
        query: {
          'destination': criteria.destination,
          'checkIn': _dateFormat.format(criteria.checkIn),
          'checkOut': _dateFormat.format(criteria.checkOut),
          'adults': criteria.adults,
          'children': criteria.children,
          'rooms': criteria.rooms,
          'currency': 'GBP',
          'limit': limit,
          'offset': offset,
        },
      );

      final data = response.data;
      final rawHotels = data is List
          ? data
          : data is Map
              ? data['hotels'] ?? data['Hotels'] ?? const []
              : const [];
      if (rawHotels is! List) return const [];
      return rawHotels
          .whereType<Map>()
          .map((item) => Hotel.fromJson(Map<String, dynamic>.from(item)))
          .where((hotel) => hotel.price > 0)
          .toList(growable: false);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final responseData = error.response?.data;
      final message =
          responseData is Map ? responseData['message']?.toString() : null;
      if (status == 400) {
        throw Exception(message ?? 'Please check your hotel search details.');
      }
      if (status == 503) {
        throw Exception(
            'Hotel search is temporarily unavailable. Please try again.');
      }
      throw Exception(message ?? 'Unable to load hotels. Please try again.');
    }
  }

  @override
  Future<Hotel> getHotelDetails(String hotelId) async {
    try {
      final response = await _apiClient.get<dynamic>('/hotels/$hotelId');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return Hotel.fromJson(data);
      }
      throw Exception('Unable to load hotel details.');
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final responseData = error.response?.data;
      final message =
          responseData is Map ? responseData['message']?.toString() : null;
      if (status == 404) {
        throw Exception('Hotel not found.');
      }
      throw Exception(message ?? 'Unable to load hotel details.');
    }
  }

  @override
  Future<List<HotelOffer>> getHotelOffers(
    String hotelId,
    HotelSearchCriteria criteria, {
    int? roomQuantity,
  }) async {
    try {
      final response = await _apiClient.get<dynamic>(
        '/hotels/$hotelId/offers',
        query: {
          'checkIn': _dateFormat.format(criteria.checkIn),
          'checkOut': _dateFormat.format(criteria.checkOut),
          'adults': criteria.adults,
          'children': criteria.children,
          'rooms': roomQuantity ?? criteria.rooms,
          'currency': 'GBP',
        },
      );

      final data = response.data;
      final rawOffers = data is List
          ? data
          : data is Map
              ? data['offers'] ?? data['Offers'] ?? const []
              : const [];
      if (rawOffers is! List) return const [];
      return rawOffers
          .whereType<Map>()
          .map((item) => HotelOffer.fromJson(Map<String, dynamic>.from(item)))
          .where((offer) => offer.price > 0)
          .toList(growable: false);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final responseData = error.response?.data;
      final message =
          responseData is Map ? responseData['message']?.toString() : null;
      if (status == 400) {
        throw Exception(message ?? 'Please check your hotel booking details.');
      }
      if (status == 503) {
        throw Exception(
            'Hotel offers are temporarily unavailable. Please try again.');
      }
      throw Exception(message ?? 'Unable to load hotel offers.');
    }
  }

  @override
  Future<HotelOffer> verifyHotelOffer(
    String hotelId,
    HotelOffer offer,
    HotelSearchCriteria criteria,
    int rooms,
  ) async {
    try {
      final response = await _apiClient.get<dynamic>(
        '/hotels/$hotelId/offers/${Uri.encodeComponent(offer.offerId)}/verify',
        query: {
          'checkIn': _dateFormat.format(criteria.checkIn),
          'checkOut': _dateFormat.format(criteria.checkOut),
          'adults': criteria.adults,
          'children': criteria.children,
          'rooms': rooms,
          'currency': 'GBP',
        },
      );
      if (response.data is Map) {
        final verified =
            HotelOffer.fromJson(Map<String, dynamic>.from(response.data));
        if (verified.offerId.isNotEmpty && verified.price > 0) return verified;
      }
      throw Exception('The selected hotel room is no longer available.');
    } on DioException catch (error) {
      throw Exception(_apiErrorMessage(error, 'Unable to verify this room.'));
    }
  }

  @override
  Future<int> saveBookingDraft({
    required String draftSessionId,
    required String hotelId,
    required String hotelName,
    required HotelOffer offer,
    required HotelSearchCriteria criteria,
    required Map<String, String> guest,
    required List<Map<String, dynamic>> additionalGuests,
    required double total,
    int? draftBookingId,
    int roomQuantity = 1,
  }) async {
    final passengerNames = [
      '${guest['firstName'] ?? ''} ${guest['lastName'] ?? ''}'.trim(),
      ...additionalGuests.map(
        (item) => '${item['firstName'] ?? ''} ${item['lastName'] ?? ''}'.trim(),
      ),
    ].where((name) => name.isNotEmpty).join(', ');
    try {
      final response = await _apiClient.post<dynamic>(
        '/bookings/draft',
        data: {
          'draftSessionId': draftSessionId,
          if (draftBookingId != null) 'draftBookingId': draftBookingId,
          'flightId': 0,
          'seatsBooked': roomQuantity,
          'bookingClass': offer.roomName.substring(
            0,
            offer.roomName.length > 50 ? 50 : offer.roomName.length,
          ),
          'passengerNames': passengerNames.length > 255
              ? passengerNames.substring(0, 255)
              : passengerNames,
          'passengerDetailsJson': jsonEncode({
            'leadGuest': guest,
            'additionalGuests': additionalGuests,
          }),
          'flightSnapshotJson': jsonEncode({
            'departure': criteria.destination,
            'destination': hotelName,
            'flightNumber': offer.roomName,
            'departureTime':
                '${_dateFormat.format(criteria.checkIn)}T00:00:00Z',
            'arrivalTime': '${_dateFormat.format(criteria.checkOut)}T00:00:00Z',
            'hotelId': hotelId,
            'offerId': offer.offerId,
            'hotelName': hotelName,
            'roomName': offer.roomName,
            'checkIn': _dateFormat.format(criteria.checkIn),
            'checkOut': _dateFormat.format(criteria.checkOut),
            'product': 'hotel',
          }),
          'contactEmail': guest['email'],
          'contactPhone': guest['phone'],
          'contactPhoneCountry': guest['country'],
          'contactCountryOfResidence': guest['country'],
          'quotedTotal': total,
          'dataSource': hotelId.toLowerCase().startsWith('hotelbeds:')
              ? 'HotelBeds'
              : 'Amadeus',
          'hotelOfferId': offer.offerId,
          'hotelId': hotelId,
          'bookingType': 'HOTEL',
          'adultCount': criteria.adults,
          'childCount': criteria.children,
        },
      );
      final data = response.data;
      if (data is Map) {
        final rawId = data['id'] ?? data['Id'] ?? data['bookingId'];
        final id = rawId is num ? rawId.toInt() : int.tryParse('$rawId');
        if (id != null && id > 0) return id;
      }
      throw const FormatException(
        'The booking service did not return a draft booking ID.',
      );
    } on DioException catch (error) {
      throw Exception(
        _apiErrorMessage(error, 'Unable to prepare your hotel booking.'),
      );
    }
  }

  @override
  Future<String> createPaymentIntent({
    required String hotelId,
    required String offerId,
    required double amount,
    required String currency,
    required String guestEmail,
  }) async {
    try {
      final response = await _apiClient.post<dynamic>(
        '/hotels/payment-intent',
        data: {
          'hotelId': hotelId,
          'offerId': offerId,
          'amount': amount,
          'currency': currency,
          'summary': 'Hotel booking: $hotelId',
          'guestEmail': guestEmail,
        },
      );
      final data = response.data;
      if (data is Map) {
        final secret = data['clientSecret'] ?? data['ClientSecret'];
        if (secret is String && secret.isNotEmpty) return secret;
      }
      throw const FormatException(
        'Card payment setup returned no client secret.',
      );
    } on DioException catch (error) {
      throw Exception(
        _apiErrorMessage(error, 'Unable to start card payment.'),
      );
    }
  }

  @override
  Future<HotelBookingConfirmation> createBooking(
    Map<String, dynamic> booking,
  ) async {
    try {
      final response = await _apiClient.post<dynamic>(
        '/hotels/book',
        data: booking,
        receiveTimeout: const Duration(seconds: 90),
      );
      if (response.data is Map) {
        return HotelBookingConfirmation.fromJson(
          Map<String, dynamic>.from(response.data),
        );
      }
      throw const FormatException(
        'The hotel booking service returned an invalid confirmation.',
      );
    } on DioException catch (error) {
      throw Exception(
        _apiErrorMessage(error, 'Unable to complete hotel booking.'),
      );
    }
  }

  String _apiErrorMessage(DioException error, String fallback) {
    final data = error.response?.data;
    if (data is String && data.trim().isNotEmpty) return data.trim();
    if (data is Map) {
      for (final key in ['message', 'error', 'title']) {
        final message = data[key]?.toString().trim();
        if (message != null && message.isNotEmpty) return message;
      }
      final errors = data['errors'];
      if (errors is Map) {
        final messages = errors.values
            .expand((value) => value is List ? value : [value])
            .map((value) => value.toString().trim())
            .where((message) => message.isNotEmpty)
            .toList();
        if (messages.isNotEmpty) return messages.join(' ');
      }
    }
    return fallback;
  }
}
