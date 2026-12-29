import 'package:carlton_leisure_app/core/network/api_client.dart';
import 'package:carlton_leisure_app/features/car/data/repositories/car_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('creates a car hire payment intent through the car API', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {'clientSecret': 'pi_secret'},
            ),
          );
        },
      ),
    );

    final clientSecret = await CarRepositoryImpl(apiClient).createPaymentIntent(
      vehicleId: 'amadeus-car-1',
      amount: 125.5,
      guestEmail: 'driver@example.com',
    );

    expect(clientSecret, 'pi_secret');
    expect(request!.method, 'POST');
    expect(request!.uri.path, endsWith('/api/car-hire/payment-intent'));
    expect(request!.data, {
      'vehicleId': 'amadeus-car-1',
      'amount': 125.5,
      'currency': 'GBP',
      'summary': 'Car hire booking',
      'guestEmail': 'driver@example.com',
    });
  });

  test('persists car booking and returns the backend confirmation', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    final bookingRequest = {
      'paymentIntentId': 'pi_succeeded',
      'total': 125.5,
    };
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {
                ...bookingRequest,
                'reference': 'CL-CH-12345678',
                'bookingStatus': 'Confirmed',
              },
            ),
          );
        },
      ),
    );

    final booking =
        await CarRepositoryImpl(apiClient).createBooking(bookingRequest);

    expect(request!.method, 'POST');
    expect(request!.uri.path, endsWith('/api/car-hire/bookings'));
    expect(request!.data, bookingRequest);
    expect(booking['reference'], 'CL-CH-12345678');
    expect(booking['bookingStatus'], 'Confirmed');
  });

  test('loads persisted bookings for the signed-in customer', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    final requests = <String>[];
    var bookingRequestCount = 0;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          requests.add(options.uri.path);
          if (options.uri.path.endsWith('/car-hire/bookings/my') &&
              bookingRequestCount++ == 0) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response<dynamic>(
                  requestOptions: options,
                  statusCode: 401,
                ),
                type: DioExceptionType.badResponse,
              ),
            );
            return;
          }
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: [
                {
                  'bookingId': 12,
                  'reference': 'CL-CH-12345678',
                  'bookingStatus': 'Confirmed',
                  'paymentStatus': 'Paid',
                  'total': 125.5,
                  'currency': 'GBP',
                  'vehicle': {
                    'name': 'Compact car',
                    'agencyName': 'Sample Rental',
                  },
                  'pickupLocation': 'London',
                  'dropoffLocation': 'Heathrow',
                  'pickupDate': '2027-01-10T09:00:00Z',
                  'dropoffDate': '2027-01-12T09:00:00Z',
                  'rentalDays': 2,
                  'extras': [
                    {'name': 'Child seat'},
                  ],
                },
              ],
            ),
          );
        },
      ),
    );

    final bookings = await CarRepositoryImpl(apiClient).getMyBookings();

    expect(request!.method, 'GET');
    expect(request!.uri.path, endsWith('/api/car-hire/bookings/my'));
    expect(requests, [
      endsWith('/api/car-hire/bookings/my'),
      endsWith('/api/Auth/refresh'),
      endsWith('/api/car-hire/bookings/my'),
    ]);
    expect(bookings, hasLength(1));
    expect(bookings.single.reference, 'CL-CH-12345678');
    expect(bookings.single.vehicleName, 'Compact car');
    expect(bookings.single.companyName, 'Sample Rental');
    expect(bookings.single.pickupLocation, 'London');
    expect(bookings.single.rentalDays, 2);
    expect(bookings.single.extras, ['Child seat']);
  });
}
