import '../../../../core/di/injection.dart';
import '../../data/repositories/cruise_booking_repository.dart';
import '../../domain/entities/cruise_booking_session.dart';

Map<String, dynamic> cruiseBookingPayload(CruiseBookingSession session) {
  final cruise = session.cruise;
  final sailing = session.sailing;
  final cabin = session.cabin;
  if (cruise == null || cabin == null || session.guestDetails.email.isEmpty) {
    throw StateError('Complete the sailing and guest details before payment.');
  }

  return {
    'cruiseId': cruise.id,
    'selectedDate': sailing?.dateFrom.isNotEmpty == true
        ? sailing!.dateFrom
        : session.selectedDate,
    'sailingDateRef': sailing?.dateRef ?? session.selectedDate,
    'cabinGradeId': cabin.id,
    'cabinCategoryCode': cabin.categoryCode,
    'cabinName': cabin.name,
    'cabinType': cabin.type,
    'adults': session.guests,
    'children': 0,
    'cabinsCount': session.cabinsCount,
    'guests': session.guestDetails.toJson(),
    'selectedAddons':
        session.selectedAddons.map((addon) => addon.toJson()).toList(),
    'expectedAmount': session.totalPrice,
    'currency': 'GBP',
    'paymentMethod': session.paymentMethod,
    'paymentIntentId': session.stripePaymentIntentId,
    'paypalOrderId': session.paypalOrderId,
    'paypalCaptureId': session.paypalCaptureId,
    'payWithWallet': session.payWithWallet,
    'barclaycardReference': session.barclaycardReference,
    'superPaySessionId': session.superPaySessionId,
    'coinGateOrderId': session.coinGateOrderId,
  };
}

Future<Map<String, dynamic>> completeCruiseBooking({
  required String paymentMethod,
  String? paymentReference,
}) async {
  final session = getIt<CruiseBookingSession>();
  session.paymentMethod = paymentMethod;
  if (paymentMethod == 'barclaycard') {
    session.barclaycardReference = paymentReference;
  }
  final booking = await getIt<CruiseBookingRepository>()
      .createBooking(cruiseBookingPayload(session));
  session.completedBooking = booking;
  return booking;
}
