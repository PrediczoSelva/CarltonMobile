import 'package:carlton_leisure_app/features/flight/domain/entities/popular_flight_route.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a popular route from the API contract', () {
    final route = PopularFlightRoute.fromJson({
      'origin': '  Colombo (CMB) ',
      'destination': 'London (LHR)',
      'searchCount': 123,
    });

    expect(route.origin, 'Colombo (CMB)');
    expect(route.destination, 'London (LHR)');
    expect(route.searchCount, 123);
  });

  test('rejects invalid popular route records', () {
    expect(
      () => PopularFlightRoute.fromJson({
        'origin': '',
        'destination': 'London (LHR)',
        'searchCount': 123,
      }),
      throwsFormatException,
    );
  });

  test('allows seed routes without a recorded search count', () {
    final route = PopularFlightRoute.fromJson({
      'origin': 'Colombo (CMB)',
      'destination': 'London (LHR)',
    });

    expect(route.searchCount, 0);
  });
}
