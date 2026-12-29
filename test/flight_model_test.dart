import 'package:carlton_leisure_app/features/flight/domain/entities/flight.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('falls back to totalPrice when a multi-city offer price is zero', () {
    final flight = Flight.fromJson({
      'id': 42,
      'airline': 'Test Airways',
      'origin': 'CMB',
      'destination': 'LHR',
      'price': 0,
      'totalPrice': 842.5,
      'currency': 'GBP',
    });

    expect(flight.price, 842.5);
    expect(flight.currency, 'GBP');
  });

  test('reads totalAmount from PascalCase provider responses', () {
    final flight = Flight.fromJson({
      'Id': 43,
      'Airline': 'Test Airways',
      'Departure': 'CMB',
      'Destination': 'LHR',
      'TotalAmount': '1250.75',
    });

    expect(flight.price, 1250.75);
  });

  test('recognizes Atlas offers by routing identifier when source is missing',
      () {
    final flight = Flight.fromJson({
      'id': 42,
      'DataSource': 'MultiCity',
      'AtlasRoutingIdentifier': 'atlas-route-1',
      'airline': 'Test Airways',
      'origin': 'CMB',
      'destination': 'LHR',
    });

    expect(flight.id, 42);
    expect(flight.source, 'Atlas');
    expect(flight.bookingKey, 'atlas-route-1');
  });
}
