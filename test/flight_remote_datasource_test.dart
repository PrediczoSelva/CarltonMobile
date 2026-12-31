import 'dart:convert';

import 'package:carlton_leisure_app/core/device/device_id_provider.dart';
import 'package:carlton_leisure_app/core/network/api_client.dart';
import 'package:carlton_leisure_app/features/flight/data/datasources/flight_remote_datasource_impl.dart';
import 'package:carlton_leisure_app/features/flight/domain/entities/flight_search_criteria.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('search sends multi-city legs to the website search endpoint', () async {
    final apiClient = ApiClient();
    RequestOptions? request;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<dynamic>(requestOptions: options, data: <dynamic>[]),
          );
        },
      ),
    );

    await FlightRemoteDatasourceImpl(
      apiClient,
      _FixedDeviceIdProvider(),
    ).searchFlights(
      FlightSearchCriteria(
        origin: 'Colombo (CMB)',
        destination: 'London (LHR)',
        departureDate: DateTime(2026, 8, 2),
        passengers: 2,
        tripType: 'multi-city',
        multiCityLegs: [
          FlightSegmentCriteria(
            origin: 'Colombo (CMB)',
            destination: 'London (LHR)',
            departureDate: DateTime(2026, 8, 2),
          ),
          FlightSegmentCriteria(
            origin: 'London (LHR)',
            destination: 'Paris (CDG)',
            departureDate: DateTime(2026, 8, 8),
          ),
        ],
      ),
    );

    expect(request!.method, 'GET');
    expect(request!.uri.path, endsWith('/api/flights/search'));
    expect(
      request!.uri.queryParameters,
      containsPair('from', 'CMB'),
    );
    expect(request!.uri.queryParameters, containsPair('to', 'LHR'));
    expect(
      request!.uri.queryParameters,
      containsPair('deviceId', 'mobile-test-device'),
    );
    expect(request!.uri.queryParameters, containsPair('date', '2026-08-02'));
    expect(request!.uri.queryParameters, containsPair('adults', '2'));
    expect(
      request!.uri.queryParameters['segments'],
      Uri.encodeComponent(
        jsonEncode([
          {
            'id': 1,
            'from': 'Colombo (CMB)',
            'to': 'London (LHR)',
            'departing': '2026-08-02',
          },
          {
            'id': 2,
            'from': 'London (LHR)',
            'to': 'Paris (CDG)',
            'departing': '2026-08-08',
          },
        ]),
      ),
    );
  });

  test('repeated searches reach the server for history tracking', () async {
    final apiClient = ApiClient();
    var requests = 0;
    apiClient.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests++;
          handler.resolve(
            Response<dynamic>(requestOptions: options, data: <dynamic>[]),
          );
        },
      ),
    );
    final datasource = FlightRemoteDatasourceImpl(
      apiClient,
      _FixedDeviceIdProvider(),
    );
    final criteria = FlightSearchCriteria(
      origin: 'Colombo (CMB)',
      destination: 'London (LHR)',
      departureDate: DateTime(2026, 8, 2),
      passengers: 1,
      tripType: 'one-way',
    );

    await datasource.searchFlights(criteria);
    await datasource.searchFlights(criteria);

    expect(requests, 2);
  });
}

class _FixedDeviceIdProvider implements DeviceIdProvider {
  @override
  Future<String> getDeviceId() async => 'mobile-test-device';
}
