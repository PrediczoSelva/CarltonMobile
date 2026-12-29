import '../../../flight/domain/entities/flight.dart';
import '../../../flight/domain/entities/flight_search_criteria.dart';
import '../../../hotel/domain/entities/hotel.dart';
import '../../../hotel/domain/entities/hotel_booking_confirmation.dart';
import '../../../hotel/domain/entities/hotel_search_criteria.dart';
import '../../../hotel/data/repositories/hotel_repository.dart';
import '../../../car/domain/entities/car_search_criteria.dart';
import '../../../car/domain/entities/car_vehicle.dart';
import 'passenger.dart';

class CarBookingRecord {
  CarBookingRecord({
    required this.reference,
    required this.car,
    required this.criteria,
    required this.totalPrice,
    required this.extras,
    required this.guest,
    required this.paymentLast4,
    required this.bookingDate,
  });

  final String reference;
  final CarVehicle car;
  final CarSearchCriteria criteria;
  final double totalPrice;
  final List<String> extras;
  final Map<String, String> guest;
  final String? paymentLast4;
  final DateTime bookingDate;

  String get status => 'Confirmed';
}

class HotelBookingSession {
  Hotel? hotel;
  HotelSearchCriteria? searchCriteria;
  HotelOffer? selectedOffer;
  int roomQuantity = 1;
  double get totalPrice => selectedOffer != null
      ? (selectedOffer!.price + selectedOffer!.taxes) * roomQuantity
      : 0.0;
  String? guestName;
  String? guestEmail;
  String? guestPhone;
}

/// Shared session that carries booking data across multiple screens
/// (search results -> passenger details -> summary -> payment -> confirmation).
/// Registered as a singleton in DI so every screen reads the same instance.
class BookingSession {
  CarBookingRecord? carBooking;
  FlightSearchCriteria? searchCriteria;
  List<Flight> outboundFlights = [];
  List<Flight> returnFlights = [];
  Flight? selectedOutboundFlight;
  Flight? selectedReturnFlight;
  List<Passenger> passengers = [];
  String? contactEmail;
  String? contactPhone;
  String? contactCountry;
  String? paymentMethod;
  String? paymentMetadataJson;
  String? stripePaymentIntentId;
  String? paypalOrderId;
  String? paypalCaptureId;
  bool payWithWallet = false;
  int? walletPayUserId;
  String? barclaycardReference;
  String? barclaycardLast4;
  double? totalPrice;
  String? currency;
  String? bookingReference;
  String? pnr;
  String? bookingStatus;
  int? bookingId;
  List<Map<String, dynamic>>? selectedTravelers;

  /// True when the active booking is a hotel booking, false for flights.
  /// Hotel flows use "guest" wording while flights use "passenger" wording.
  bool isHotelBooking = false;
  String? hotelId;
  String? hotelName;
  HotelSearchCriteria? hotelSearchCriteria;
  HotelOffer? selectedHotelOffer;
  int hotelRoomQuantity = 1;
  Map<String, String> hotelLeadGuest = {};
  List<Map<String, dynamic>> hotelAdditionalGuests = [];
  String? hotelEmergencyContact;
  String? hotelPaymentLast4;
  String? hotelBookingReference;
  int? hotelDraftBookingId;
  HotelBookingConfirmation? hotelBookingConfirmation;
  String? hotelPaymentIntentId;
  double? hotelPaidAmount;

  bool get hasPassengerData => passengers.isNotEmpty;

  bool get hasSelectedFlight => selectedOutboundFlight != null;

  double get totalFlightPrice {
    var total = 0.0;
    if (selectedOutboundFlight != null) {
      total += selectedOutboundFlight!.price;
    }
    if (selectedReturnFlight != null) {
      total += selectedReturnFlight!.price;
    }
    return total;
  }

  double get totalPriceWithTaxes => (totalPrice ?? totalFlightPrice) * 1.14;

  void reset() {
    carBooking = null;
    searchCriteria = null;
    outboundFlights = [];
    returnFlights = [];
    selectedOutboundFlight = null;
    selectedReturnFlight = null;
    passengers = [];
    contactEmail = null;
    contactPhone = null;
    contactCountry = null;
    paymentMethod = null;
    paymentMetadataJson = null;
    stripePaymentIntentId = null;
    paypalOrderId = null;
    paypalCaptureId = null;
    payWithWallet = false;
    walletPayUserId = null;
    barclaycardReference = null;
    barclaycardLast4 = null;
    totalPrice = null;
    currency = null;
    bookingReference = null;
    pnr = null;
    bookingStatus = null;
    bookingId = null;
    selectedTravelers = null;
    isHotelBooking = false;
    hotelId = null;
    hotelName = null;
    hotelSearchCriteria = null;
    selectedHotelOffer = null;
    hotelRoomQuantity = 1;
    hotelLeadGuest = {};
    hotelAdditionalGuests = [];
    hotelEmergencyContact = null;
    hotelPaymentLast4 = null;
    hotelBookingReference = null;
    hotelDraftBookingId = null;
    hotelBookingConfirmation = null;
    hotelPaymentIntentId = null;
    hotelPaidAmount = null;
  }
}
