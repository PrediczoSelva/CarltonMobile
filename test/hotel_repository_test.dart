import 'dart:convert';

import 'package:carlton_leisure_app/core/network/api_client.dart';
import 'package:carlton_leisure_app/features/hotel/data/repositories/hotel_repository.dart';
import 'package:carlton_leisure_app/features/hotel/data/repositories/hotel_repository_impl.dart';
import 'package:carlton_leisure_app/features/hotel/domain/entities/hotel_search_criteria.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('refreshes auth and retries when hotel bookings return unauthorized',
      () async {
    final apiClient = ApiClient();
    final requests = <String>[];
    var hotelRequestCount = 0;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final path = options.uri.path;
          requests.add(path);
          if (path.endsWith('/hotels/bookings/my') &&
              hotelRequestCount++ == 0) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response<dynamic>(
                  requestOptions: options,
                  statusCode: 401,
                  data: {'message': 'Unauthorized'},
                ),
                type: DioExceptionType.badResponse,
              ),
            );
            return;
          }
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: path.endsWith('/hotels/bookings/my') ? [] : {},
            ),
          );
        },
      ),
    );

    final bookings = await HotelRepositoryImpl(apiClient).getMyBookings();

    expect(bookings, isEmpty);
    expect(requests, hasLength(3));
    expect(requests[0], endsWith('/hotels/bookings/my'));
    expect(requests[1], endsWith('/Auth/refresh'));
    expect(requests[2], endsWith('/hotels/bookings/my'));
  });

  test('loads persisted hotel bookings for the signed-in customer', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: [
                {
                  'Id': 42,
                  'BookingReference': 'CLH-123456',
                  'HotelId': 'HOTEL1',
                  'HotelName': 'Sample Hotel',
                  'CheckIn': '2027-01-10',
                  'CheckOut': '2027-01-12',
                  'Adults': 2,
                  'Children': 1,
                  'Rooms': 1,
                  'RoomName': 'Deluxe room',
                  'Destination': 'London',
                  'Price': 240,
                  'Taxes': 0,
                  'Currency': 'GBP',
                  'BookingStatus': 'CONFIRMED',
                  'PaymentStatus': 'Paid',
                  'Guest': {
                    'FirstName': 'Taylor',
                    'LastName': 'Guest',
                    'Email': 'taylor@example.com',
                    'Phone': '+44123456789',
                    'Country': 'GB',
                  },
                },
              ],
            ),
          );
        },
      ),
    );

    final bookings = await HotelRepositoryImpl(apiClient).getMyBookings();

    expect(request!.method, 'GET');
    expect(request!.uri.path, endsWith('/api/hotels/bookings/my'));
    expect(bookings, hasLength(1));
    expect(bookings.single.bookingReference, 'CLH-123456');
    expect(bookings.single.hotelName, 'Sample Hotel');
    expect(bookings.single.price, 240);
    expect(bookings.single.bookingStatus, 'CONFIRMED');
    expect(bookings.single.guest.email, 'taylor@example.com');
  });

  test('verifies and maps the backend hotel offer price', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {
                'OfferId': 'OFFER1',
                'RoomName': 'Deluxe room',
                'Price': 240,
                'Taxes': 35,
                'Currency': 'GBP',
                'Refundable': true,
                'AvailableQuantity': 1,
                'MaxOccupancy': 2,
              },
            ),
          );
        },
      ),
    );

    final offer = await HotelRepositoryImpl(apiClient).verifyHotelOffer(
      'HOTEL1',
      const HotelOffer(
        offerId: 'OFFER1',
        roomName: 'Deluxe room',
        price: 220,
        taxes: 30,
        currency: 'GBP',
        refundable: true,
        availableQuantity: 1,
        maxOccupancy: 2,
      ),
      HotelSearchCriteria(
        destination: 'London',
        checkIn: DateTime(2027, 1, 10),
        checkOut: DateTime(2027, 1, 12),
        adults: 2,
        children: 0,
        rooms: 1,
      ),
      1,
    );

    expect(request!.method, 'GET');
    expect(
        request!.uri.path, endsWith('/api/hotels/HOTEL1/offers/OFFER1/verify'));
    expect(request!.uri.queryParameters, {
      'checkIn': '2027-01-10',
      'checkOut': '2027-01-12',
      'adults': '2',
      'children': '0',
      'rooms': '1',
      'currency': 'GBP',
    });
    expect(offer.price, 240);
    expect(offer.taxes, 35);
  });

  test('requests live availability for the selected room quantity', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: [
                {
                  'OfferId': 'OFFER1',
                  'RoomName': 'Deluxe room',
                  'Price': 240,
                  'Taxes': 35,
                  'Currency': 'GBP',
                  'AvailableQuantity': 2,
                  'MaxOccupancy': 2,
                },
              ],
            ),
          );
        },
      ),
    );

    final offers = await HotelRepositoryImpl(apiClient).getHotelOffers(
      'HOTEL1',
      HotelSearchCriteria(
        destination: 'London',
        checkIn: DateTime(2027, 1, 10),
        checkOut: DateTime(2027, 1, 12),
        adults: 2,
        children: 0,
        rooms: 1,
      ),
      roomQuantity: 2,
    );

    expect(request!.uri.path, endsWith('/api/hotels/HOTEL1/offers'));
    expect(request!.uri.queryParameters['rooms'], '2');
    expect(offers.single.availableQuantity, 2);
  });

  test('persists hotel booking draft and reads the backend draft id', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {'id': 13},
            ),
          );
        },
      ),
    );

    final id = await HotelRepositoryImpl(apiClient).saveBookingDraft(
      draftSessionId: 'hotel-draft-session-1',
      hotelId: 'HOTEL1',
      hotelName: 'Sample Hotel',
      offer: const HotelOffer(
        offerId: 'OFFER1',
        roomName: 'Deluxe room',
        price: 240,
        taxes: 35,
        currency: 'GBP',
        refundable: true,
        availableQuantity: 1,
        maxOccupancy: 2,
      ),
      criteria: HotelSearchCriteria(
        destination: 'London',
        checkIn: DateTime(2027, 1, 10),
        checkOut: DateTime(2027, 1, 12),
        adults: 2,
        children: 0,
        rooms: 1,
      ),
      guest: const {
        'firstName': 'Taylor',
        'lastName': 'Guest',
        'email': 'taylor@example.com',
        'phone': '+44123456789',
        'country': 'GB',
      },
      additionalGuests: const [
        {'firstName': 'Jordan', 'lastName': 'Guest', 'age': 8},
      ],
      total: 240,
    );

    final body = request!.data as Map<String, dynamic>;
    expect(request!.method, 'POST');
    expect(request!.uri.path, endsWith('/api/bookings/draft'));
    expect(id, 13);
    expect(body['bookingType'], 'HOTEL');
    expect(body['hotelOfferId'], 'OFFER1');
    expect(body['contactEmail'], 'taylor@example.com');
    expect(body['quotedTotal'], 240);
    expect(body['passengerNames'], 'Taylor Guest, Jordan Guest');
    expect(
      (jsonDecode(body['flightSnapshotJson'] as String) as Map)['product'],
      'hotel',
    );
    final passengerDetails =
        jsonDecode(body['passengerDetailsJson'] as String) as Map;
    expect((passengerDetails['leadGuest'] as Map)['country'], 'GB');
    expect(
      (passengerDetails['additionalGuests'] as List).single['age'],
      8,
    );
  });

  test('posts hotel booking details and parses the backend confirmation',
      () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {
                'Id': 42,
                'BookingReference': 'CLH-123456',
                'HotelId': 'HOTEL1',
                'HotelName': 'Sample Hotel',
                'HotelOrderId': 'ORDER-9',
                'ConfirmationNumber': 'CONF-9',
                'CheckIn': '2027-01-10',
                'CheckOut': '2027-01-12',
                'Adults': 2,
                'Children': 1,
                'Rooms': 1,
                'RoomName': 'Deluxe room',
                'Price': 240,
                'Taxes': 0,
                'Currency': 'GBP',
                'BookingStatus': 'CONFIRMED',
                'PaymentStatus': 'Paid',
                'AdditionalGuests': [
                  {'FirstName': 'Jordan', 'LastName': 'Guest', 'Age': 8},
                ],
                'Guest': {
                  'FirstName': 'Taylor',
                  'LastName': 'Guest',
                  'Email': 'taylor@example.com',
                  'Phone': '+44123456789',
                  'Country': 'GB',
                },
              },
            ),
          );
        },
      ),
    );

    final booking = await HotelRepositoryImpl(apiClient).createBooking({
      'hotelId': 'HOTEL1',
      'offerId': 'OFFER1',
      'paymentIntentId': 'pi_confirmed',
      'expectedAmount': 240,
      'draftBookingId': 11,
    });

    expect(request!.method, 'POST');
    expect(request!.uri.path, endsWith('/api/hotels/book'));
    expect(request!.data, {
      'hotelId': 'HOTEL1',
      'offerId': 'OFFER1',
      'paymentIntentId': 'pi_confirmed',
      'expectedAmount': 240,
      'draftBookingId': 11,
    });
    expect(booking.bookingReference, 'CLH-123456');
    expect(booking.confirmationNumber, 'CONF-9');
    expect(booking.hotelOrderId, 'ORDER-9');
    expect(booking.bookingStatus, 'CONFIRMED');
    expect(booking.paymentStatus, 'Paid');
    expect(booking.price + booking.taxes, 240);
    expect(booking.guest.email, 'taylor@example.com');
    expect(booking.additionalGuests.single.firstName, 'Jordan');
    expect(booking.additionalGuests.single.age, 8);
  });

  test('surfaces the backend hotel booking error message', () async {
    final apiClient = ApiClient();
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 409,
                data: {'message': 'The selected room is no longer available.'},
              ),
            ),
          );
        },
      ),
    );

    await expectLater(
      HotelRepositoryImpl(apiClient).createBooking(const {}),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('The selected room is no longer available.'),
        ),
      ),
    );
  });
}
