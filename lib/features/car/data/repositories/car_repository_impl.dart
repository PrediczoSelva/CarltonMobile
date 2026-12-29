import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/car_hire_booking.dart';
import '../../domain/entities/car_search_criteria.dart';
import '../../domain/entities/car_vehicle.dart';
import 'car_repository.dart';

class CarRepositoryImpl implements CarRepository {
  CarRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;
  static final _dateFormat = DateFormat('yyyy-MM-dd');

  @override
  Future<List<CarVehicle>> searchCars(CarSearchCriteria criteria) async {
    try {
      final response =
          await _apiClient.get<dynamic>('/car-hire/search', query: {
        'pickupLocation': criteria.pickupLocation,
        'dropoffLocation': criteria.dropoffLocation,
        'sameDropoff': criteria.sameDropoff,
        'pickupDate': _dateFormat.format(criteria.pickupDate),
        'returnDate': _dateFormat.format(criteria.returnDate),
        'pickupTime': criteria.pickupTime,
        'returnTime': criteria.returnTime,
        'driverAge': criteria.driverAge,
        if (criteria.promoCode?.trim().isNotEmpty == true)
          'promoCode': criteria.promoCode,
        'sort': 'recommended',
      });
      if (response.data is! List) return const [];
      return (response.data as List).whereType<Map>().map((item) {
        return CarVehicle.fromJson(Map<String, dynamic>.from(item));
      }).toList(growable: false);
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map ? data['message']?.toString() : null;
      throw Exception(message ?? 'Unable to load cars. Please try again.');
    }
  }

  @override
  Future<String> createPaymentIntent({
    required String vehicleId,
    required double amount,
    required String guestEmail,
  }) async {
    try {
      final response = await _apiClient.post<dynamic>(
        '/car-hire/payment-intent',
        data: {
          'vehicleId': vehicleId,
          'amount': amount,
          'currency': 'GBP',
          'summary': 'Car hire booking',
          'guestEmail': guestEmail,
        },
      );
      final data = response.data;
      final clientSecret =
          data is Map ? data['clientSecret'] ?? data['ClientSecret'] : null;
      if (clientSecret is String && clientSecret.isNotEmpty) {
        return clientSecret;
      }
      throw const FormatException(
        'The car payment service did not return a client secret.',
      );
    } on DioException catch (error) {
      throw Exception(_apiErrorMessage(
        error,
        'Unable to start car hire payment.',
      ));
    }
  }

  @override
  Future<Map<String, dynamic>> createBooking(
    Map<String, dynamic> booking,
  ) async {
    try {
      final response = await _apiClient.post<dynamic>(
        '/car-hire/bookings',
        data: booking,
      );
      final data = response.data;
      if (data is Map) {
        final result = Map<String, dynamic>.from(data);
        final reference = result['reference'] ?? result['bookingReference'];
        if (reference is String && reference.isNotEmpty) return result;
      }
      throw const FormatException(
        'The car booking service returned an invalid confirmation.',
      );
    } on DioException catch (error) {
      throw Exception(_apiErrorMessage(
        error,
        'Unable to complete car hire booking.',
      ));
    }
  }

  @override
  Future<List<CarHireBooking>> getMyBookings() async {
    try {
      final response = await _getMyBookingsResponse();
      if (response.data is! List) {
        throw const FormatException(
          'The car booking service returned an unexpected response.',
        );
      }
      return (response.data as List).map((item) {
        if (item is! Map) {
          throw const FormatException(
            'The car booking service returned an invalid booking.',
          );
        }
        return CarHireBooking.fromJson(Map<String, dynamic>.from(item));
      }).toList(growable: false);
    } on DioException catch (error) {
      throw Exception(_apiErrorMessage(
        error,
        'Unable to load car bookings.',
      ));
    }
  }

  Future<Response<dynamic>> _getMyBookingsResponse() async {
    try {
      return await _apiClient.get<dynamic>('/car-hire/bookings/my');
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      await _apiClient.post<dynamic>('/Auth/refresh');
      return _apiClient.get<dynamic>('/car-hire/bookings/my');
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
    }
    return fallback;
  }
}
