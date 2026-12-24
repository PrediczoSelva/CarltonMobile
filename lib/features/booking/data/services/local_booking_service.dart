import 'package:hive_flutter/hive_flutter.dart';
import 'package:carlton_leisure_app/features/flight/domain/entities/flight.dart';
import 'package:carlton_leisure_app/features/booking/domain/entities/passenger.dart';
import 'package:carlton_leisure_app/core/constants/app_constants.dart';

class LocalBookingService {
  static const String _boxName = AppConstants.boxLocalBookings;
  static Box? _box;

  static Future<void> init() async {
    _box = await Hive.openBox(_boxName);
  }

  static Box get box {
    if (_box == null || !_box!.isOpen) {
      throw StateError('LocalBookingService not initialized. Call init() first.');
    }
    return _box!;
  }

  static Future<void> saveBooking({
    required Flight flight,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String paymentMethod,
    required String status,
    String? pnr,
  }) async {
    final booking = {
      'id': flight.id,
      'pnr': pnr ?? 'LOCAL-${DateTime.now().millisecondsSinceEpoch}',
      'airline': flight.airline,
      'flightCode': flight.flightCode,
      'origin': flight.origin,
      'destination': flight.destination,
      'departureTime': flight.departureTime.toIso8601String(),
      'arrivalTime': flight.arrivalTime.toIso8601String(),
      'price': flight.price,
      'currency': flight.currency,
      'status': status,
      'bookingDate': DateTime.now().toIso8601String(),
      'passengers': passengers.map((p) => {
        'firstName': p.firstName,
        'lastName': p.lastName,
        'passengerType': p.passengerType,
        'dateOfBirth': p.dateOfBirth?.toIso8601String(),
        'passportNumber': p.passportNumber,
        'nationality': p.country,
      }).toList(),
      'contactEmail': contactEmail,
      'contactPhone': contactPhone,
      'paymentMethod': paymentMethod,
      'source': flight.source,
    };

    final key = 'booking_${booking['id']}_${DateTime.now().millisecondsSinceEpoch}';
    await box.put(key, booking);
  }

  static List<Map<String, dynamic>> getAllBookings() {
    return box.values
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList()
      ..sort((a, b) {
        final dateA = DateTime.tryParse(a['bookingDate'] as String? ?? '') ?? DateTime.now();
        final dateB = DateTime.tryParse(b['bookingDate'] as String? ?? '') ?? DateTime.now();
        return dateB.compareTo(dateA);
      });
  }

  static Future<void> clearAll() async {
    await box.clear();
  }
}