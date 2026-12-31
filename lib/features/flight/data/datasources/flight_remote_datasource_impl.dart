import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/flight.dart';
import '../../domain/entities/flight_search_criteria.dart';
import 'flight_remote_datasource.dart';

class FlightRemoteDatasourceImpl implements FlightRemoteDatasource {
  FlightRemoteDatasourceImpl(this._apiClient);

  final ApiClient _apiClient;
  final Map<String, (List<Flight>, DateTime)> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 5);
  static const Duration _searchTimeout = Duration(seconds: 60);

  static const String _basePath = '/flights';

  String _cacheKey(FlightSearchCriteria criteria) {
    final dateStr = DateFormat('yyyy-MM-dd').format(criteria.departureDate);
    final returnStr = criteria.returnDate != null
        ? DateFormat('yyyy-MM-dd').format(criteria.returnDate!)
        : '';
    return '${criteria.originCode}|${criteria.destinationCode}|$dateStr|$returnStr|${criteria.passengers}|${criteria.cabinClass}|${criteria.tripType}|${criteria.outboundTime}|${criteria.returnTime}|${criteria.multiCityLegs.map((leg) => '${leg.origin}-${leg.destination}-${DateFormat('yyyy-MM-dd').format(leg.departureDate)}').join(',')}';
  }

  List<dynamic> _extractList(dynamic data) {
    if (data == null) return [];
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      for (final key in ['flights', 'data', 'results', 'items', 'value']) {
        final val = data[key];
        if (val is List) return val;
      }
    }
    return [];
  }

  @override
  Future<List<Flight>> searchFlights(FlightSearchCriteria criteria) async {
    final key = _cacheKey(criteria);
    final cached = _cache[key];
    if (cached != null && DateTime.now().difference(cached.$2) < _cacheTtl) {
      if (kDebugMode) {
        debugPrint('[FlightSearch] cache hit for $key');
      }
      return cached.$1;
    }

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(criteria.departureDate);
      final legs = criteria.multiCityLegs;
      final query = <String, dynamic>{
        'from': criteria.originCode,
        'to': criteria.destinationCode,
        'date': dateStr,
        'adults': criteria.passengers,
        'children': 0,
        'infants': 0,
        'tripType': criteria.tripType,
        'cabinClass': criteria.cabinClass,
        if (criteria.returnDate != null)
          'returnDate': DateFormat('yyyy-MM-dd').format(criteria.returnDate!),
        if (criteria.outboundTime != null)
          'outboundTime': criteria.outboundTime,
        if (criteria.returnTime != null) 'returnTime': criteria.returnTime,
        if (criteria.tripType == 'multi-city')
          'segments': Uri.encodeComponent(
            jsonEncode([
              for (var index = 0; index < legs.length; index++)
                {
                  'id': index + 1,
                  'from': legs[index].origin,
                  'to': legs[index].destination,
                  'departing': DateFormat('yyyy-MM-dd')
                      .format(legs[index].departureDate),
                },
            ]),
          ),
      };
      final response = await _apiClient.get<dynamic>(
        '$_basePath/search',
        query: query,
        receiveTimeout: _searchTimeout,
      );

      final flights = _parseFlights(response.data);
      _cache[key] = (flights, DateTime.now());
      if (kDebugMode) {
        debugPrint(
            '[FlightSearch] searchFlights: ${flights.length} flights from /api/flights/search');
        for (final f in flights) {
          debugPrint(
              '[FlightSearch]   $f | origin=${f.origin} dest=${f.destination} price=${f.price} ${f.currency} source=${f.source}');
        }
      }
      return flights;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (kDebugMode) {
        debugPrint(
            '[FlightSearch] DioException: $code, data: ${e.response?.data}');
      }
      if (code == 503) {
        throw Exception(
            'Flight search service is temporarily unavailable. Please try again.');
      }
      if (code == 400) {
        final msg = e.response?.data is Map
            ? (e.response?.data as Map)['message'] as String?
            : null;
        throw Exception(
            msg ?? 'Invalid search parameters. Please check your input.');
      }
      if (code == 401) {
        throw Exception('Please log in to continue.');
      }
      if (code == 404) return [];
      throw Exception('Failed to search flights. Try again.');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FlightSearch] Error: $e');
      }
      throw Exception('Failed to search flights. Try again.');
    }
  }

  @override
  Future<List<Flight>> getAllFlights() async {
    try {
      final response = await _apiClient.get<dynamic>(_basePath);
      final flights = _parseFlights(response.data);
      if (kDebugMode && flights.isNotEmpty) {
        debugPrint(
            '[FlightSearch] getAllFlights: ${flights.length} catalog flights loaded');
        for (final f in flights) {
          debugPrint(
              '[FlightSearch]   $f | origin=${f.origin} dest=${f.destination} price=${f.price} ${f.currency} source=${f.source}');
        }
      }
      return flights;
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint(
            '[FlightSearch] getAllFlights error: ${e.response?.statusCode}, ${e.response?.data}');
      }
      if (e.response?.statusCode == 404) return [];
      throw Exception('Failed to load flights.');
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FlightSearch] getAllFlights error: $e');
      }
      return [];
    }
  }

  @override
  Future<List<Flight>> getRecommendations() async {
    try {
      final response = await _apiClient.get<dynamic>(
        '$_basePath/recommendations',
        receiveTimeout: _searchTimeout,
      );
      final data = response.data;
      final featuredFlights = data is List
          ? data
          : data is Map
              ? data['featuredFlights'] ??
                  data['flights'] ??
                  data['results'] ??
                  data['items'] ??
                  const []
              : const [];
      if (featuredFlights is! List) return [];

      final flights = featuredFlights
          .whereType<Map>()
          .map((json) => Flight.fromJson(Map<String, dynamic>.from(json)))
          .toList(growable: false);

      if (kDebugMode) {
        debugPrint(
            '[FlightSearch] getRecommendations: ${flights.length} featured flights');
        for (final f in flights) {
          debugPrint(
              '[FlightSearch]   $f | origin=${f.origin} dest=${f.destination} price=${f.price} ${f.currency} source=${f.source}');
        }
      }
      if (flights.isNotEmpty) return flights;

      // Some deployments expose the live catalog but not the optional
      // recommendations projection. Keep the home page live in that case.
      return getAllFlights();
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint(
            '[FlightSearch] getRecommendations error: ${e.response?.statusCode}, ${e.response?.data}');
      }
      return [];
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FlightSearch] getRecommendations error: $e');
      }
      return [];
    }
  }

  List<Flight> _parseFlights(dynamic data) {
    final list = _extractList(data);
    return list
        .map((json) => Flight.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Flight?> getFlightById(int id) async {
    try {
      final response = await _apiClient.get<dynamic>('$_basePath/$id');
      if (response.data == null) return null;
      final list = _extractList(response.data);
      if (list.isNotEmpty) {
        return Flight.fromJson(list.first as Map<String, dynamic>);
      }
      if (response.data is Map<String, dynamic>) {
        return Flight.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } on DioException {
      return null;
    }
  }
}
