import 'package:carlton_leisure_app/core/constants/app_constants.dart';
import 'package:carlton_leisure_app/core/network/api_client.dart';
import 'package:carlton_leisure_app/features/cruise/data/repositories/cruise_booking_repository.dart';
import 'package:carlton_leisure_app/features/cruise/data/repositories/cruise_repository_impl.dart';
import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise_destination.dart';
import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise_booking_summary.dart';
import 'package:carlton_leisure_app/features/cruise/domain/entities/cruise_search_criteria.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a cruise booking response for My Bookings', () {
    final booking = CruiseBookingSummary.fromJson({
      'Id': 12,
      'BookingReference': 'CRZ-123456',
      'Status': 'Confirmed',
      'PaymentStatus': 'Paid',
      'Currency': 'GBP',
      'SelectedDate': '2026-09-10',
      'FinalPaidAmount': 2469,
      'Cruise': {'Title': 'Mediterranean Escape', 'ShipName': 'Ocean Star'},
      'SelectedCabin': {'Name': 'Balcony'},
      'Guests': {
        'AdditionalGuests': [{}, {}],
      },
    });

    expect(booking.bookingReference, 'CRZ-123456');
    expect(booking.cruiseTitle, 'Mediterranean Escape');
    expect(booking.selectedDate, DateTime(2026, 9, 10));
    expect(booking.totalPrice, 2469);
    expect(booking.guestCount, 3);
  });

  test('rejects cruise bookings with an invalid sailing date', () {
    expect(
      () => CruiseBookingSummary.fromJson({'SelectedDate': 'not-a-date'}),
      throwsFormatException,
    );
  });

  test('loads cruise bookings from the authenticated My Bookings endpoint',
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
              data: [
                {
                  'Id': 12,
                  'BookingReference': 'CRZ-123456',
                  'SelectedDate': '2026-09-10',
                },
              ],
            ),
          );
        },
      ),
    );

    final bookings = await CruiseBookingRepository(apiClient).getMyBookings();

    expect(request!.uri.path, endsWith('/api/Cruises/bookings/my'));
    expect(bookings.single.bookingReference, 'CRZ-123456');
  });

  test('search sends selected filters to the Carlton Cruises API', () async {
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
                  'Id': 'cruise-1',
                  'Title': 'Mediterranean Escape',
                  'CruiseLine': 'Carlton Cruises',
                  'ShipName': 'Ocean Star',
                  'ShipRating': 4.7,
                  'ReviewsCount': 120,
                  'Destination': 'Western Mediterranean',
                  'DeparturePort': 'Southampton',
                  'ReturnPort': 'Southampton',
                  'DurationNights': 7,
                  'DepartureDates': ['2026-09-10'],
                  'Itinerary': [
                    {
                      'Day': 1,
                      'Port': 'Barcelona',
                      'Country': 'Spain',
                      'Arrives': '08:00',
                      'Departs': '18:00',
                      'Activity': 'Explore the old town.',
                      'Highlights': ['Historic centre'],
                      'Unlocode': 'ESBCN',
                      'Latitude': 41.39,
                      'Longitude': 2.17,
                      'PortSummary': 'A Mediterranean port city.',
                      'PortImageUrl': 'https://example.com/barcelona.jpg',
                    },
                  ],
                  'HeroImage': 'https://example.com/cruise.jpg',
                  'Overview': 'A week at sea.',
                  'Highlights': ['Rome'],
                  'Inclusions': ['Meals'],
                  'Tags': ['Family'],
                  'StartingPrice': 1234.5,
                  'Cabins': [
                    {
                      'Id': 'cabin-1',
                      'Name': 'Balcony',
                      'CategoryCode': 'BAL',
                      'PricePerPerson': 1234.5,
                      'AvailableCount': 4,
                    },
                  ],
                  'Sailings': {
                    '2026-09-10': {
                      'DateRef': 'date-1',
                      'DateFrom': '2026-09-10',
                      'StartingPrice': 1234.5,
                      'Cabins': [
                        {
                          'Id': 'cabin-1',
                          'Name': 'Balcony',
                          'CategoryCode': 'BAL',
                          'PricePerPerson': 1234.5,
                          'AvailableCount': 4,
                        },
                      ],
                    },
                  },
                },
              ],
            ),
          );
        },
      ),
    );

    final cruises = await CruiseRepositoryImpl(apiClient).searchCruises(
      const CruiseSearchCriteria(
        destination: 'Western Mediterranean',
        departurePort: 'Southampton & Portsmouth',
        departureMonth: '2026-09',
        duration: '4-7',
        guests: 2,
        cabinsCount: 1,
        cruiseLine: 'Carlton Cruises',
        search: 'Mediterranean Escape',
        cruiseStyle: 'family',
        routeType: 'round-trip',
      ),
    );

    expect(request!.method, 'GET');
    expect(request!.uri.path, endsWith('/api/Cruises'));
    expect(
      request!.uri.queryParameters,
      {
        'destination': 'Western Mediterranean',
        'departurePort': 'Southampton & Portsmouth',
        'departureMonth': '2026-09',
        'duration': '4-7',
        'cruiseLine': 'Carlton Cruises',
        'search': 'Mediterranean Escape',
        'cruiseStyle': 'family',
        'routeType': 'round-trip',
      },
    );
    expect(
        request!.uri.toString(), isNot(contains('Southampton & Portsmouth')));
    expect(request!.headers['Accept'], 'application/json');
    expect(request!.headers['X-App-Code'], AppConstants.appCode);
    expect(cruises, hasLength(1));
    expect(cruises.single.title, 'Mediterranean Escape');
    expect(cruises.single.startingPrice, 1234.5);
    expect(cruises.single.cabins.single.pricePerPerson, 1234.5);
    expect(cruises.single.itinerary.single.port, 'Barcelona');
    expect(cruises.single.itinerary.single.unlocode, 'ESBCN');
    expect(
      cruises.single.itinerary.single.portSummary,
      'A Mediterranean port city.',
    );
    expect(
      cruises.single.sailings['2026-09-10']?.cabins.single.availableCount,
      4,
    );
  });

  test('search returns an empty list when the API returns no cruises',
      () async {
    final apiClient = ApiClient();
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<dynamic>(requestOptions: options, data: <dynamic>[]),
          );
        },
      ),
    );

    final cruises = await CruiseRepositoryImpl(apiClient).searchCruises(
      const CruiseSearchCriteria(
        destination: '',
        departurePort: '',
        departureMonth: '',
        duration: 'all',
        guests: 1,
        cabinsCount: 1,
      ),
    );

    expect(cruises, isEmpty);
  });

  test('loads backend destination suggestions', () async {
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
                  'Id': 'danube',
                  'Name': 'Danube',
                  'Image': 'https://example.com/danube.jpg',
                  'Tagline': 'European river cruises',
                  'CruisesCount': 39,
                },
              ],
            ),
          );
        },
      ),
    );

    final destinations =
        await CruiseRepositoryImpl(apiClient).getDestinations();

    expect(request!.uri.path, endsWith('/api/Cruises/destinations'));
    expect(destinations, hasLength(1));
    expect(destinations.single, isA<CruiseDestination>());
    expect(destinations.single.name, 'Danube');
    expect(destinations.single.cruisesCount, 39);
  });

  test('loads live cabin prices for a selected sailing', () async {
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
                'DateRef': 'date/ref 1',
                'HolidayRef': 'holiday-1',
                'DateFrom': '2026-09-10',
                'StartingPrice': 1234.5,
                'Cabins': [
                  {
                    'Id': 'balcony-1',
                    'Name': 'Balcony',
                    'CategoryCode': 'BAL',
                    'PricePerPerson': 1234.5,
                    'AvailableCount': 4,
                    'Availability': 'available',
                  },
                ],
                'Itinerary': [],
              },
            ),
          );
        },
      ),
    );

    final sailing = await CruiseRepositoryImpl(apiClient)
        .getSailingDetail('cruise/1', 'date/ref 1');

    expect(
      request!.uri.path,
      endsWith('/api/Cruises/cruise%2F1/sailings/date%2Fref%201'),
    );
    expect(sailing.dateFrom, '2026-09-10');
    expect(sailing.cabins.single.pricePerPerson, 1234.5);
    expect(sailing.cabins.single.availableCount, 4);
  });
}
