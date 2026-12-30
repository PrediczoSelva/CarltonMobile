import '../models/atlas_verify_response.dart';
import '../models/amadeus_verify_response.dart';
import '../models/travelport_verify_response.dart';
import '../models/booking_model.dart';
import '../models/booking_request_model.dart';
import '../models/e_ticket_models.dart';
import '../../domain/entities/schedule_change.dart';

abstract class BookingRemoteDatasource {
  Future<BookingModel> createBooking(BookingRequest request);
  Future<BookingModel> saveDraftBooking(Map<String, dynamic> payload);
  Future<List<BookingModel>> getUserBookings();
  Future<BookingModel?> getBookingById(int id);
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
  Future<BookingModel> atlasBook({
    required String sessionId,
    required String routingIdentifier,
    required List<Map<String, dynamic>> passengers,
    required Map<String, dynamic> contact,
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
  Future<BookingModel> amadeusBook({
    required String amadeusOfferToken,
    required String verifyId,
    required String stripePaymentIntentId,
    required double baseFareTotal,
    required List<Map<String, dynamic>> passengers,
    required Map<String, dynamic> contact,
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
    String? bookingGroupId,
    String? bookingType,
    String? legLabel,
    int? draftBookingId,
  });

  Future<Map<String, dynamic>> accelyaVerify({
    required String accelyaOfferToken,
    required int adultCount,
    required int childCount,
    required int infantCount,
  });
  Future<BookingModel> accelyaBook({
    required String accelyaOfferToken,
    required List<Map<String, dynamic>> passengers,
    required Map<String, dynamic> contact,
    required String bookingClass,
    required double quotedTotal,
    String? flightSnapshotJson,
    String? bookingGroupId,
    String? bookingType,
    String? legLabel,
    int? draftBookingId,
    bool deferCarltonPayment = false,
    bool isGuest = false,
  });
  Future<void> linkSplitBookings({
    required int leadBookingId,
    required List<int> siblingBookingIds,
    required double customerTotal,
    bool isGuest = false,
  });
  Future<void> abortSplitBookings({
    required List<int> bookingIds,
    required String reason,
    bool isGuest = false,
  });

  Future<TravelportVerifyResponse> travelportVerify({
    required String fareKey,
    required int adults,
    required int children,
    required int infants,
  });
  Future<BookingModel> travelportBook({
    required String fareKey,
    required List<String> segmentKeys,
    required List<Map<String, dynamic>> passengers,
    required Map<String, dynamic> contact,
    required String bookingClass,
    required double quotedTotal,
    double providerBaseFare = 0,
    String? flightSnapshotJson,
    String? stripePaymentIntentId,
    bool isGuest = false,
    bool deferCarltonPayment = false,
  });

  Future<BookingModel> finalizeBookingPayment({
    required int bookingId,
    required String stripePaymentIntentId,
    String? paymentMetadataJson,
  });

  Future<ETicketData> getETicketStatus(int bookingId);
  Future<ETicketData> downloadETicket(int bookingId);
}