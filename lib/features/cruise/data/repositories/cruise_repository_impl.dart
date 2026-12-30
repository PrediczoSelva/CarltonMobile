import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/cruise.dart';
import '../../domain/entities/cruise_destination.dart';
import '../../domain/entities/cruise_search_criteria.dart';
import '../../domain/entities/cruise_sailing_option.dart';
import 'cruise_repository.dart';

class CruiseRepositoryImpl implements CruiseRepository {
  CruiseRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<Cruise>> searchCruises(CruiseSearchCriteria criteria) async {
    try {
      final query = <String, dynamic>{};
      void addFilter(String name, String value) {
        final normalized = value.trim();
        if (normalized.isNotEmpty) query[name] = normalized;
      }

      addFilter('destination', criteria.destination);
      addFilter('departurePort', criteria.departurePort);
      addFilter('departureMonth', criteria.departureMonth);
      if (criteria.duration.toLowerCase() != 'all') {
        addFilter('duration', criteria.duration);
      }
      addFilter('cruiseLine', criteria.cruiseLine);
      addFilter('search', criteria.search);
      addFilter('cruiseStyle', criteria.cruiseStyle);
      addFilter('routeType', criteria.routeType);

      final response = await _apiClient.get<dynamic>('/Cruises', query: query);
      final data = response.data;
      if (data is! List) {
        throw const FormatException(
            'The cruise service returned an unexpected response.');
      }
      return data
          .map((item) {
            if (item is! Map) {
              throw const FormatException(
                  'The cruise service returned an invalid cruise.');
            }
            return Cruise.fromJson(Map<String, dynamic>.from(item));
          })
          .toList(growable: false);
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map ? data['message']?.toString() : null;
      throw Exception(message ?? 'Unable to load cruises. Please try again.');
    }
  }

  @override
  Future<List<CruiseDestination>> getDestinations() async {
    try {
      final response = await _apiClient.get<dynamic>('/Cruises/destinations');
      if (response.data is! List) {
        throw const FormatException(
            'The cruise service returned invalid destinations.');
      }
      return (response.data as List)
          .whereType<Map>()
          .map((item) => CruiseDestination.fromJson(
              Map<String, dynamic>.from(item)))
          .where((destination) => destination.name.isNotEmpty)
          .toList(growable: false);
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map ? data['message']?.toString() : null;
      throw Exception(message ?? 'Unable to load cruise destinations.');
    }
  }

  @override
  Future<CruiseSailingOption> getSailingDetail(
    String cruiseId,
    String dateOrRef,
  ) async {
    try {
      final response = await _apiClient.get<dynamic>(
        '/Cruises/${Uri.encodeComponent(cruiseId)}/sailings/${Uri.encodeComponent(dateOrRef)}',
      );
      if (response.data is! Map) {
        throw const FormatException(
            'The cruise service returned invalid sailing details.');
      }
      return CruiseSailingOption.fromJson(
          Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map ? data['message']?.toString() : null;
      throw Exception(message ?? 'Unable to load this sailing. Please try again.');
    }
  }
}
