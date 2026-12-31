import '../entities/booking.dart';
import '../../../flight/domain/entities/flight.dart';
import '../entities/passenger.dart';
import '../entities/schedule_change.dart';
import '../../data/models/atlas_verify_response.dart';
import '../../data/models/amadeus_verify_response.dart';
import '../../data/models/travelport_verify_response.dart';
import '../../data/models/e_ticket_models.dart';

abstract class BookingRepository {
  Future<Booking> createBooking({
    required int flightId,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    String bookingClass = 'Economy',
    bool isRoundTrip = false,
    bool payWithWallet = false,
    String? paymentMethod,
    String? paymentMetadataJson,
  });

  Future<Booking> createSplitBooking({
    required Flight flight,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String contactCountryCode,
    required String bookingClass,
    required double customerTotal,
  });

  Future<List<Booking>> getUserBookings();
  Future<Booking?> getBookingById(int id);
  Future<void> cancelBooking(int id);

  Future<List<ScheduleChange>> getScheduleChanges();
  Future<ScheduleChange?> getScheduleChangeForBooking(int bookingId);
  Future<void> acceptScheduleChange(int bookingId);
  Future<void> requestRefundForScheduleChange(int bookingId);

  Future<AtlasVerifyResponse> atlasVerify({
    required String routingIdentifier,
    required int adultCount,
    required int childCount,
    required int infantCount,
  });

  Future<Booking> createAtlasBooking({
    required String routingIdentifier,
    required List<Passenger> passengers,
    required String contactName,
    required String contactEmail,
    required String contactPhone,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    String? stripePaymentIntentId,
    bool isGuest = false,
    bool deferCarltonPayment = false,
  });

  Future<AmadeusVerifyResponse> amadeusVerify({
    required String amadeusOfferToken,
    required int adultCount,
    required int childCount,
    required int infantCount,
  });

  Future<Booking> createAmadeusBooking({
    required String amadeusOfferToken,
    required String verifyId,
    required String stripePaymentIntentId,
    required double baseFareTotal,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    bool isGuest = false,
    String? paypalOrderId,
    String? paypalCaptureId,
    bool payWithWallet = false,
    int? walletUserId,
    String? barclaycardReference,
    String? barclaycardLast4,
    bool deferCarltonPayment = false,
  });

  Future<Booking> createAccelyaBooking({
    required String accelyaOfferToken,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String contactCountryCode,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    bool isGuest = false,
    bool deferCarltonPayment = false,
  });

  Future<TravelportVerifyResponse> travelportVerify({
    required String fareKey,
    required int adults,
    required int children,
    required int infants,
  });

  Future<Booking> createTravelportBooking({
    required String fareKey,
    required List<String> segmentKeys,
    required List<Passenger> passengers,
    required String contactEmail,
    required String contactPhone,
    required String bookingClass,
    required double quotedTotal,
    double providerBaseFare = 0,
    String? flightSnapshotJson,
    String? stripePaymentIntentId,
    bool isGuest = false,
    bool deferCarltonPayment = false,
  });

  Future<Booking> finalizeBookingPayment({
    required int bookingId,
    required String stripePaymentIntentId,
    String? paymentMetadataJson,
  });

  Future<ETicketData> getETicketStatus(int bookingId);
  Future<ETicketData> downloadETicket(int bookingId);
}
