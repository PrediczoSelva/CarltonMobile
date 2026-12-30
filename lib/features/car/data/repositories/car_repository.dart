import '../../domain/entities/car_hire_booking.dart';
import '../../domain/entities/car_search_criteria.dart';
import '../../domain/entities/car_vehicle.dart';

abstract class CarRepository {
  Future<List<CarVehicle>> searchCars(CarSearchCriteria criteria);

  Future<String> createPaymentIntent({
    required String vehicleId,
    required double amount,
    required String guestEmail,
  });

  Future<Map<String, dynamic>> createBooking(Map<String, dynamic> booking);

  Future<List<CarHireBooking>> getMyBookings();
}
