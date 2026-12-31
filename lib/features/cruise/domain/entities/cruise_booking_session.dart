import 'cruise.dart';
import 'cruise_addon.dart';
import 'cruise_guest_details.dart';
import 'cruise_sailing_option.dart';

class CruiseBookingSession {
  Cruise? cruise;
  int guests = 1;
  int cabinsCount = 1;
  String selectedDate = '';
  CruiseSailingOption? sailing;
  CruiseCabin? cabin;
  List<CruiseAddon> selectedAddons = [];
  CruiseGuestDetails guestDetails = const CruiseGuestDetails();
  Map<String, dynamic>? completedBooking;
  String? paymentMethod;
  String? stripePaymentIntentId;
  String? paypalCaptureId;
  String? barclaycardReference;
  String? superPaySessionId;
  String? coinGateOrderId;
  bool payWithWallet = false;
  String? paymentError;
  String? paypalOrderId;

  double get totalPrice =>
      (cabin?.pricePerPerson ??
              sailing?.startingPrice ??
              cruise?.startingPrice ??
              0) *
          guests +
      selectedAddons.fold(
        0,
        (total, addon) => total + addon.pricePerPerson * guests,
      );

  void begin(
    Cruise selectedCruise, {
    required int guests,
    required int cabinsCount,
  }) {
    cruise = selectedCruise;
    this.guests = guests.clamp(1, 8).toInt();
    this.cabinsCount = cabinsCount.clamp(1, 4).toInt();
    selectedDate = selectedCruise.departureDates.isEmpty
        ? ''
        : selectedCruise.departureDates.first;
    sailing = null;
    cabin = null;
    selectedAddons = [];
    guestDetails = CruiseGuestDetails(
      additionalGuests: List.generate(
        this.guests - 1,
        (_) => const CruiseGuestPassenger(),
      ),
    );
    completedBooking = null;
    paymentMethod = null;
    stripePaymentIntentId = null;
    paypalCaptureId = null;
    barclaycardReference = null;
    payWithWallet = false;
    paymentError = null;
    paypalOrderId = null;
    superPaySessionId = null;
    coinGateOrderId = null;
  }

  void clear() {
    cruise = null;
    guests = 1;
    cabinsCount = 1;
    selectedDate = '';
    sailing = null;
    cabin = null;
    selectedAddons = [];
    guestDetails = const CruiseGuestDetails();
    completedBooking = null;
    paymentMethod = null;
    stripePaymentIntentId = null;
    paypalCaptureId = null;
    barclaycardReference = null;
    payWithWallet = false;
    paymentError = null;
    paypalOrderId = null;
    superPaySessionId = null;
    coinGateOrderId = null;
  }
}
