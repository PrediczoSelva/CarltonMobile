import 'package:flutter/foundation.dart';

class Flight {
  const Flight({
    required this.id,
    required this.airline,
    required this.flightCode,
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.arrivalTime,
    required this.duration,
    required this.stops,
    required this.stopLocations,
    required this.price,
    required this.currency,
    required this.aircraft,
    this.bookingKey,
    this.source = '',
    this.seatsAvailable = 0,
    this.segmentKeys = const [],
    this.providerOfferId,
    this.splitOfferJson,
  });

  factory Flight.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('[Flight.fromJson] keys=${json.keys.toList()}');
    }

    String? _s(dynamic a,
        [dynamic b,
        dynamic c,
        dynamic d,
        dynamic e,
        dynamic f,
        dynamic g,
        dynamic h]) {
      for (final v in [a, b, c, d, e, f, g, h]) {
        if (v is String && v.isNotEmpty) return v;
      }
      return null;
    }

    int? _i(dynamic a,
        [dynamic b,
        dynamic c,
        dynamic d,
        dynamic e,
        dynamic f,
        dynamic g,
        dynamic h]) {
      for (final v in [a, b, c, d, e, f, g, h]) {
        if (v is int) return v;
        if (v is String) {
          final parsed = int.tryParse(v);
          if (parsed != null) return parsed;
        }
        if (v is List && v.isNotEmpty) {
          // For segmentKeys, use hash
          return v.join('|').hashCode.abs();
        }
      }
      return null;
    }

    num? _n(List<dynamic> values) {
      num? zeroValue;
      for (final v in values) {
        if (v is num) {
          if (v != 0) return v;
          zeroValue ??= v;
        }
        if (v is String) {
          final parsed = num.tryParse(v);
          if (parsed != null) {
            if (parsed != 0) return parsed;
            zeroValue ??= parsed;
          }
        }
      }
      return zeroValue;
    }

    DateTime? _dt(dynamic a, [dynamic b, dynamic c, dynamic d, dynamic e]) {
      for (final v in [a, b, c, d, e]) {
        if (v is String && v.isNotEmpty) {
          final parsed = DateTime.tryParse(v);
          if (parsed != null) return parsed;
        }
      }
      return null;
    }

    int _generateIdFromData(Map<String, dynamic> json) {
      // Try to generate a stable ID from available data
      final segments = json['segmentKeys'] as List<dynamic>?;
      final providerOfferId = json['providerOfferId'] as String?;
      final bookingKey = json['bookingKey'] as String?;

      if (segments != null && segments.isNotEmpty) {
        final combined = segments.join('|');
        return combined.hashCode.abs();
      }
      if (providerOfferId != null && providerOfferId.isNotEmpty) {
        return providerOfferId.hashCode.abs();
      }
      if (bookingKey != null && bookingKey.isNotEmpty) {
        return bookingKey.hashCode.abs();
      }
      // Fallback: hash from flight code + origin + destination + departure
      final code = json['flightCode'] as String? ?? '';
      final origin = json['origin'] as String? ?? '';
      final dest = json['destination'] as String? ?? '';
      final dep = json['departureTime'] as String? ?? '';
      return '$code|$origin|$dest|$dep'.hashCode.abs();
    }

    final route = json['route'] as Map<String, dynamic>? ??
        json['Route'] as Map<String, dynamic>?;
    final priceObj =
        json['price'] is Map ? json['price'] as Map<String, dynamic> : null;
    final atlasRoutingIdentifier =
        _s(json['atlasRoutingIdentifier'], json['AtlasRoutingIdentifier']);
    final amadeusOfferToken =
        _s(json['amadeusOfferToken'], json['AmadeusOfferToken']);
    final rawSource = _s(
        json['source'], json['Source'], json['dataSource'], json['DataSource']);
    final normalizedSource = rawSource?.toLowerCase() ?? '';
    final source = normalizedSource.contains('atlas')
        ? rawSource!
        : atlasRoutingIdentifier != null
            ? 'Atlas'
            : normalizedSource.contains('amadeus')
                ? rawSource!
                : amadeusOfferToken != null
                    ? 'Amadeus'
                    : rawSource ?? '';

    return Flight(
      id: _i(
              json['id'],
              json['flightId'],
              json['Id'],
              json['flightID'],
              json['providerOfferId'],
              json['provider_offer_id'],
              json['segmentKeys'],
              json['bookingKey']) ??
          _generateIdFromData(json),
      airline: _s(json['airline'], json['airlineName'], json['Airline'],
              json['carrier'], json['carrierName']) ??
          '',
      flightCode: _s(json['flightCode'], json['flightNumber'],
              json['FlightCode'], json['flightNo'], json['flightIata']) ??
          '',
      origin: _s(
            json['origin'],
            json['departure'],
            json['originAirport'],
            json['from'],
            json['departureAirport'],
          ) ??
          _s(route?['origin'], route?['originAirport'], route?['from'],
              route?['departureAirport'], route?['departure']) ??
          '',
      destination: _s(
            json['destination'],
            json['destinationAirport'],
            json['to'],
            json['arrivalAirport'],
            json['arrivalIata'],
            json['arrival'],
          ) ??
          _s(route?['destination'], route?['destinationAirport'], route?['to'],
              route?['arrivalAirport'], route?['arrival']) ??
          '',
      departureTime: _dt(
              json['departureTime'],
              json['departure'],
              json['departureDateTime'],
              json['departureAt'],
              json['departsAt']) ??
          _dt(route?['departureTime'], route?['departure']) ??
          DateTime.now(),
      arrivalTime: _dt(json['arrivalTime'], json['arrival'],
              json['arrivalDateTime'], json['arrivalAt'], json['arrivesAt']) ??
          _dt(route?['arrivalTime'], route?['arrival']) ??
          DateTime.now(),
      duration: _s(json['duration'], json['travelTime'], json['Duration'],
              json['journeyTime'], json['flightDuration']) ??
          '',
      stops: _i(json['stops'], json['numberOfStops'], json['Stops'],
              json['stopCount']) ??
          0,
      stopLocations: (json['stopLocations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      price: _n([
            priceObj?['amount'],
            priceObj?['price'],
            priceObj?['total'],
            priceObj?['totalAmount'],
            priceObj?['value'],
            json['price'],
            json['Price'],
            json['basePrice'],
            json['totalPrice'],
            json['TotalPrice'],
            json['totalAmount'],
            json['TotalAmount'],
          ])?.toDouble() ??
          0,
      currency: _s(json['currency'], json['currencyCode'], json['Currency'],
              priceObj?['currency']) ??
          'GBP',
      aircraft: _s(json['aircraft'], json['Aircraft'], json['airplane'],
              json['equipment'], json['aircraftType']) ??
          '',
      bookingKey: _s(
            json['bookingKey'],
            json['BookingKey'],
            atlasRoutingIdentifier,
            json['routingIdentifier'],
            amadeusOfferToken,
            json['fareKey'],
            json['FareKey'],
          ) ??
          '',
      source: source,
      seatsAvailable: _i(json['seatsAvailable'], json['SeatsAvailable'],
              json['seatsAvailable'], json['SeatsAvailable']) ??
          0,
      segmentKeys: (json['segmentKeys'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      providerOfferId: _s(json['providerOfferId'], json['ProviderOfferId']),
      splitOfferJson: _s(json['splitOfferJson'], json['SplitOfferJson']),
    );
  }

  final int id;
  final String airline;
  final String flightCode;
  final String origin;
  final String destination;
  final DateTime departureTime;
  final DateTime arrivalTime;
  final String duration;
  final int stops;
  final List<String> stopLocations;
  final double price;
  final String currency;
  final String aircraft;
  final String? bookingKey;
  final String source;
  final int seatsAvailable;
  final List<String> segmentKeys;
  final String? providerOfferId;
  final String? splitOfferJson;

  Map<String, dynamic> toJson() => {
        'id': id,
        'airline': airline,
        'flightCode': flightCode,
        'origin': origin,
        'destination': destination,
        'departureTime': departureTime.toIso8601String(),
        'arrivalTime': arrivalTime.toIso8601String(),
        'duration': duration,
        'stops': stops,
        'stopLocations': stopLocations,
        'price': price,
        'currency': currency,
        'aircraft': aircraft,
        'bookingKey': bookingKey,
        'source': source,
        'seatsAvailable': seatsAvailable,
        'segmentKeys': segmentKeys,
        'providerOfferId': providerOfferId,
        if (splitOfferJson != null) 'splitOfferJson': splitOfferJson,
      };

  String get stopsText =>
      stops == 0 ? 'Non-stop' : '$stops stop${stops > 1 ? 's' : ''}';

  @override
  String toString() => '$airline $flightCode ($origin → $destination)';
}
