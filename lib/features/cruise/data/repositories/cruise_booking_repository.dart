import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/cruise_booking_summary.dart';

class CruiseBookingRepository {
  CruiseBookingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<CruiseBookingSummary>> getMyBookings() async {
    try {
      final response = await _apiClient.get<dynamic>('/Cruises/bookings/my');
      if (response.data is! List) {
        throw const FormatException(
            'The cruise booking service returned an unexpected response.');
      }
      return (response.data as List)
          .map((item) {
            if (item is! Map) {
              throw const FormatException(
                  'The cruise booking service returned an invalid booking.');
            }
            return CruiseBookingSummary.fromJson(
                Map<String, dynamic>.from(item));
          })
          .toList(growable: false);
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map ? data['message']?.toString() : null;
      throw Exception(message ?? 'Unable to load cruise bookings.');
    }
  }

  Future<Map<String, dynamic>> createPaymentIntent({
    required String cruiseId,
    required String selectedDate,
    required String sailingDateRef,
    required String cabinGradeId,
    required double amount,
    required String guestEmail,
  }) async {
    final response = await _apiClient.post<dynamic>(
      '/Cruises/payment-intent',
      data: {
        'cruiseId': cruiseId,
        'selectedDate': selectedDate,
        'sailingDateRef': sailingDateRef,
        'cabinGradeId': cabinGradeId,
        'amount': amount,
        'currency': 'GBP',
        'summary': 'Cruise booking',
        'guestEmail': guestEmail,
      },
    );
    return _asMap(response.data, 'Unable to start card payment.');
  }

  Future<Map<String, dynamic>> createPayPalOrder({
    required double amount,
    required String summary,
  }) async {
    final response = await _apiClient.post<dynamic>(
      '/payment/paypal/create-order',
      data: {
        'amount': amount,
        'currency': 'GBP',
        'summary': summary,
        'returnUrl': 'carlton://cruise-payment/return',
        'cancelUrl': 'carlton://cruise-payment/return',
      },
    );
    return _asMap(response.data, 'Unable to create PayPal order.');
  }

  Future<Map<String, dynamic>> capturePayPalOrder(String orderId) async {
    final response = await _apiClient.post<dynamic>(
      '/payment/paypal/capture-order',
      data: {'orderId': orderId},
    );
    return _asMap(response.data, 'Unable to capture PayPal payment.');
  }

  Future<Map<String, dynamic>> createSmartpayContext(double amount) async {
    final response = await _apiClient.post<dynamic>(
      '/smartpay/cruise-capture-context',
      data: {'amount': amount, 'currency': 'GBP'},
    );
    return _asMap(response.data, 'Unable to start Barclaycard payment.');
  }

  Future<Map<String, dynamic>> createSuperPaySession(double amount) async {
    final response = await _apiClient.post<dynamic>(
      '/payment/superpay/create-session',
      data: {
        'amount': amount,
        'summary': 'Carlton cruise booking',
        'externalReference': DateTime.now().millisecondsSinceEpoch.toString(),
        'successUrl': 'carlton://cruise-payment/return?provider=superpay',
        'failureUrl': 'carlton://cruise-payment/return?provider=superpay',
        'cancelUrl': 'carlton://cruise-payment/return?provider=superpay',
      },
    );
    return _asMap(response.data, 'Unable to start SuperPay payment.');
  }

  Future<Map<String, dynamic>> getSuperPayStatus(String sessionId) async {
    final response = await _apiClient.get<dynamic>(
      '/payment/superpay/status/${Uri.encodeComponent(sessionId)}',
    );
    return _asMap(response.data, 'Unable to verify SuperPay payment.');
  }

  Future<Map<String, dynamic>> createCoinGateOrder(double amount) async {
    final response = await _apiClient.post<dynamic>(
      '/payment/coingate/create-order',
      data: {
        'amount': amount,
        'currency': 'GBP',
        'summary': 'Carlton cruise booking',
        'externalReference':
            'cruise-${DateTime.now().millisecondsSinceEpoch}',
        'successUrl': 'carlton://cruise-payment/return?provider=coingate',
      },
    );
    return _asMap(response.data, 'Unable to start cryptocurrency payment.');
  }

  Future<Map<String, dynamic>> createBooking(
      Map<String, dynamic> booking) async {
    final response = await _apiClient.post<dynamic>(
      '/Cruises/book',
      data: booking,
    );
    return _asMap(response.data, 'Unable to complete cruise booking.');
  }

  Map<String, dynamic> _asMap(dynamic value, String message) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw FormatException(message);
  }
}
