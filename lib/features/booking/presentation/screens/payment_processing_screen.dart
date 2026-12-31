import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../booking/domain/entities/booking.dart';
import '../../../booking/domain/entities/booking_session.dart';
import '../../../booking/domain/repositories/booking_repository.dart';
import '../../../booking/presentation/bloc/booking_bloc.dart';
import '../../../booking/presentation/bloc/booking_state.dart';
import '../../../flight/domain/entities/flight.dart';

class PaymentProcessingScreen extends StatefulWidget {
  const PaymentProcessingScreen({super.key});

  @override
  State<PaymentProcessingScreen> createState() =>
      _PaymentProcessingScreenState();
}

class _PaymentProcessingScreenState extends State<PaymentProcessingScreen> {
  bool _showSuccess = false;
  String? _error;

  bool _isLoadingState(BookingState state) {
    return state is BookingLoading || state is BookingInitial;
  }

  @override
  void initState() {
    super.initState();
    _createBooking();
  }

  Future<void> _createBooking() async {
    final session = getIt<BookingSession>();

    if (session.pnr != null &&
        session.bookingStatus?.toLowerCase() == 'confirmed') {
      setState(() => _showSuccess = true);
      return;
    }

    final flight = session.selectedOutboundFlight;
    if (flight == null) {
      _showError('No flight selected. Please search again.');
      return;
    }

    final source = flight.source.toLowerCase();
    final isAtlas = source.contains("atlas");
    final isAmadeus = source.contains("amadeus");
    final isAccelya = source.contains("accelya");
    final isTravelport = source.contains("travelport");
    final isProviderFlight = isAtlas || isAmadeus || isAccelya || isTravelport;

    setState(() => _error = null);

    try {
      final bookingRepository = getIt<BookingRepository>();
      final stripeIntentId = session.stripePaymentIntentId;
      final quotedTotal = session.totalPriceWithTaxes;

      if (session.bookingId != null &&
          stripeIntentId != null &&
          stripeIntentId.isNotEmpty) {
        final booking = await bookingRepository.finalizeBookingPayment(
          bookingId: session.bookingId!,
          stripePaymentIntentId: stripeIntentId,
          paymentMetadataJson: session.paymentMetadataJson,
        );
        _storeBooking(session, booking);
        if (mounted) {
          setState(() => _showSuccess = true);
        }
        return;
      }

      if (quotedTotal < 0.50) {
        throw Exception(
            'The selected flight price is too low to process payment. Please select a different flight.');
      }

      Booking booking;

      if (!isProviderFlight) {
        booking = await bookingRepository.createBooking(
          flightId: flight.id,
          passengers: session.passengers,
          contactEmail: session.contactEmail ?? '',
          contactPhone: session.contactPhone ?? '',
          bookingClass: session.searchCriteria?.cabinClass ?? 'Economy',
          isRoundTrip: session.searchCriteria?.tripType == 'round-trip',
          payWithWallet: session.payWithWallet,
          paymentMethod: session.paymentMethod,
          paymentMetadataJson: session.paymentMetadataJson,
        );
      } else if (flight.bookingKey?.trim().isEmpty != false &&
          flight.providerOfferId?.trim().isEmpty != false) {
        throw Exception(
            'This flight is missing booking details. Please go back and search again.');
      } else if (isAtlas) {
        booking = await _createAtlasBooking(
            bookingRepository, session, flight, stripeIntentId, quotedTotal);
      } else if (isAmadeus) {
        booking = await _createAmadeusBooking(
            bookingRepository, session, flight, stripeIntentId, quotedTotal);
      } else if (isAccelya) {
        if (stripeIntentId == null || stripeIntentId.isEmpty) {
          throw Exception(
              'Payment confirmation is missing. Please contact support before retrying.');
        }
        final hold = await _createAccelyaHold(
          bookingRepository,
          session,
          flight,
          quotedTotal,
        );
        if (hold.id <= 0) {
          throw Exception('The Accelya booking could not be reserved.');
        }
        booking = await bookingRepository.finalizeBookingPayment(
          bookingId: hold.id,
          stripePaymentIntentId: stripeIntentId,
          paymentMetadataJson: session.paymentMetadataJson,
        );
      } else {
        booking = await _createTravelportBooking(
            bookingRepository, session, flight, stripeIntentId, quotedTotal);
      }

      _storeBooking(session, booking);

      if (mounted) {
        setState(() => _showSuccess = true);
      }
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');
      debugPrint('[PaymentProcessing] Booking error: $message');
      _showError(message);
    }
  }

  Future<Booking> _createAccelyaHold(
    BookingRepository repo,
    BookingSession session,
    Flight flight,
    double quotedTotal,
  ) {
    final accelyaOfferToken = flight.bookingKey?.trim().isNotEmpty == true
        ? flight.bookingKey!.trim()
        : flight.providerOfferId?.trim().isNotEmpty == true
            ? flight.providerOfferId!.trim()
            : throw Exception('Missing Accelya offer token.');

    return repo.createAccelyaBooking(
      accelyaOfferToken: accelyaOfferToken,
      passengers: session.passengers,
      contactEmail: session.contactEmail ?? '',
      contactPhone: session.contactPhone ?? '',
      contactCountryCode: session.contactCountry ?? '',
      bookingClass: session.searchCriteria?.cabinClass ?? 'Economy',
      quotedTotal: quotedTotal,
      flightSnapshotJson: jsonEncode(flight.toJson()),
      deferCarltonPayment: true,
    );
  }

  void _storeBooking(BookingSession session, Booking booking) {
    session.pnr = booking.pnr.isEmpty ? null : booking.pnr;
    session.bookingReference = session.pnr;
    session.bookingStatus = booking.status;
    session.currency = booking.currency;
    session.bookingId = booking.id;
  }

  Future<Booking> _createAtlasBooking(
    BookingRepository repo,
    BookingSession session,
    Flight flight,
    String? stripeIntentId,
    double quotedTotal,
  ) async {
    final routingIdentifier = flight.bookingKey ??
        flight.providerOfferId ??
        (throw Exception('Missing Atlas routing identifier.'));

    final firstPassenger =
        session.passengers.isNotEmpty ? session.passengers.first : null;
    final contactName = firstPassenger != null
        ? '${firstPassenger.lastName}/${firstPassenger.firstName}'
        : session.contactEmail ?? 'Customer';

    final rawPhone = session.contactPhone ?? '';
    final contactPhone = _formatAtlasPhone(rawPhone);

    return repo.createAtlasBooking(
      routingIdentifier: routingIdentifier,
      passengers: session.passengers,
      contactName: contactName,
      contactEmail: session.contactEmail ?? '',
      contactPhone: contactPhone,
      bookingClass: 'Economy',
      quotedTotal: quotedTotal,
      flightSnapshotJson: jsonEncode(flight.toJson()),
      stripePaymentIntentId: stripeIntentId,
      isGuest: false,
    );
  }

  String _formatAtlasPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return raw;

    if (digits.startsWith('00')) {
      final without00 = digits.substring(2);
      if (without00.length > 3) {
        return '${without00.substring(0, 2)}-${without00.substring(2)}';
      }
      return without00;
    }

    if (digits.length > 3) {
      return '${digits.substring(0, 3)}-${digits.substring(3)}';
    }
    return digits;
  }

  Future<Booking> _createAmadeusBooking(
    BookingRepository repo,
    BookingSession session,
    Flight flight,
    String? stripeIntentId,
    double quotedTotal,
  ) async {
    final amadeusOfferToken = flight.bookingKey ??
        flight.providerOfferId ??
        (throw Exception('Missing Amadeus offer token.'));

    double? tokenBaseFare;
    try {
      final tokenJson = jsonDecode(amadeusOfferToken);
      tokenBaseFare = (tokenJson['totalAmount'] as num?)?.toDouble();
    } catch (_) {
      tokenBaseFare = null;
    }

    return repo.createAmadeusBooking(
      amadeusOfferToken: amadeusOfferToken,
      verifyId: '',
      stripePaymentIntentId: stripeIntentId ?? '',
      baseFareTotal: tokenBaseFare ?? quotedTotal,
      passengers: session.passengers,
      contactEmail: session.contactEmail ?? '',
      contactPhone: session.contactPhone ?? '',
      bookingClass: 'Economy',
      quotedTotal: quotedTotal,
      flightSnapshotJson: jsonEncode(flight.toJson()),
      isGuest: false,
      paypalOrderId: session.paypalOrderId,
      paypalCaptureId: session.paypalCaptureId,
      payWithWallet: session.payWithWallet,
      walletUserId: session.walletPayUserId,
      barclaycardReference: session.barclaycardReference,
      barclaycardLast4: session.barclaycardLast4,
    );
  }

  Future<Booking> _createTravelportBooking(
    BookingRepository repo,
    BookingSession session,
    Flight flight,
    String? stripeIntentId,
    double quotedTotal,
  ) async {
    final fareKey = flight.bookingKey?.trim().isEmpty == false
        ? flight.bookingKey!.trim()
        : flight.providerOfferId?.trim().isEmpty == false
            ? flight.providerOfferId!.trim()
            : null;

    if (fareKey == null) {
      throw Exception(
          'Missing Travelport fare key. Please go back and search again.');
    }

    return repo.createTravelportBooking(
      fareKey: fareKey,
      segmentKeys: flight.segmentKeys,
      passengers: session.passengers,
      contactEmail: session.contactEmail ?? '',
      contactPhone: session.contactPhone ?? '',
      bookingClass: 'Economy',
      quotedTotal: quotedTotal,
      providerBaseFare: quotedTotal,
      flightSnapshotJson: jsonEncode(flight.toJson()),
      stripePaymentIntentId: stripeIntentId,
      isGuest: false,
    );
  }

  void _showError(String message) {
    if (mounted) {
      setState(() => _error = message);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) context.pop();
      });
    }
  }

  void _handleState(BookingState state) {
    if (state is BookingSuccess) {
      final session = getIt<BookingSession>();
      _storeBooking(session, state.booking);

      setState(() => _showSuccess = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.payment)),
      body: BlocListener<BookingBloc, BookingState>(
        listener: (context, state) {
          if (state is BookingError) {
            _showError(state.message);
          }
          _handleState(state);
        },
        child: BlocBuilder<BookingBloc, BookingState>(
          builder: (context, state) {
            final isLoading =
                _isLoadingState(state) && !_showSuccess && _error == null;
            final session = getIt<BookingSession>();
            final price = session.totalPriceWithTaxes;

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: isLoading
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Processing booking...',
                            style: AppTextStyles.bodyLarge,
                          ),
                        ],
                      )
                    : _showSuccess
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                                size: 72,
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'Payment successful',
                                style: AppTextStyles.h3,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '£${price.toStringAsFixed(0)} paid successfully',
                                style: AppTextStyles.bodyMedium,
                              ),
                              if (session.pnr != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'PNR: ${session.pnr}',
                                  style: AppTextStyles.bodyMedium,
                                ),
                              ],
                              const SizedBox(height: 24),
                              PrimaryButton(
                                label: 'View confirmation',
                                onPressed: () =>
                                    context.push('/booking/confirmation'),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Booking failed',
                                style: AppTextStyles.h3,
                              ),
                              const SizedBox(height: 24),
                              Text(
                                _error ??
                                    'Please try again or select a different payment method.',
                                style: AppTextStyles.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 24),
                              PrimaryButton(
                                label: 'View confirmation (test)',
                                onPressed: () =>
                                    context.push('/booking/confirmation'),
                              ),
                              const SizedBox(height: 12),
                              PrimaryButton(
                                label: 'Back to payment method',
                                onPressed: () => context.pop(),
                              ),
                            ],
                          ),
              ),
            );
          },
        ),
      ),
    );
  }
}
