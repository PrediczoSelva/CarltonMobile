import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../booking/domain/entities/booking.dart';
import '../../../booking/domain/entities/booking_session.dart';
import '../../../booking/domain/repositories/booking_repository.dart';
import '../../../flight/domain/entities/flight.dart';

/// Crypto payment via CoinGate (same backend flow as the web app):
///
/// 1. Make sure a provider hold (booking) exists -> bookingId
///    (Amadeus, Atlas and Travelport are all supported via deferCarltonPayment)
/// 2. POST /payment/coingate/create-order  -> paymentUrl
/// 3. Show paymentUrl in a WebView
/// 4. GET  /payment/coingate/verify/{bookingId} (polled) -> "Paid"
///    The backend finalizes the booking itself when it sees "Paid",
///    so we go straight to the confirmation screen (NOT /booking/payment/process).
class CryptoPaymentScreen extends StatefulWidget {
  const CryptoPaymentScreen({super.key});

  @override
  State<CryptoPaymentScreen> createState() => _CryptoPaymentScreenState();
}

class _CryptoPaymentScreenState extends State<CryptoPaymentScreen> {
  static const _pollInterval = Duration(seconds: 5);
  static const _maxPollDuration = Duration(minutes: 25);

  WebViewController? _webController;
  Timer? _pollTimer;
  DateTime? _pollStartedAt;

  bool _isLoading = true; // creating hold + order
  bool _confirming = false; // manual "I have paid" check in progress
  bool _checking = false; // a verify call is in flight (prevents overlap)
  bool _done = false;
  String? _error;
  int? _bookingId;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Start: hold -> create CoinGate order -> open WebView
  // ---------------------------------------------------------------------------
  Future<void> _start() async {
    _pollTimer?.cancel();
    setState(() {
      _isLoading = true;
      _error = null;
      _done = false;
      _webController = null;
    });

    try {
      final session = getIt<BookingSession>();
      final flight = session.selectedOutboundFlight;
      if (flight == null) {
        throw Exception('No flight selected. Please go back and search again.');
      }

      final amount = session.totalPriceWithTaxes;
      if (amount < 0.50) {
        throw Exception(
            'The selected flight price is too low to process payment. Please select a different flight.');
      }

      var bookingId = _readBookingId(session);
      if (bookingId == null) {
        final hold = await _createHold(
          getIt<BookingRepository>(),
          session,
          flight,
          amount,
        );
        _storeBooking(session, hold);
        bookingId = _readBookingId(session);
      }
      if (bookingId == null) {
        throw Exception('Could not reserve the booking. Please try again.');
      }
      _bookingId = bookingId;

      final apiClient = getIt<ApiClient>();
      final response = await apiClient.post<dynamic>(
        '/payment/coingate/create-order',
        data: {
          'amount': amount,
          'currency': session.currency ?? 'GBP',
          'flightId': flight.id,
          'bookingId': bookingId,
          'draftBookingId': bookingId,
          'summary': 'Carlton flight booking (flight ${flight.flightCode})',
        },
      );

      final data = Map<String, dynamic>.from(response.data as Map);
      final paymentUrl = data['paymentUrl'] as String?;
      if (paymentUrl == null || paymentUrl.isEmpty) {
        throw Exception('Failed to get crypto payment link. Please try again.');
      }

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(onNavigationRequest: _onNavigation),
        )
        ..loadRequest(Uri.parse(paymentUrl));

      if (!mounted) return;
      setState(() {
        _webController = controller;
        _isLoading = false;
      });
      _startPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _readError(e);
        _isLoading = false;
      });
    }
  }

  int? _readBookingId(BookingSession session) {
    final raw = session.bookingId;
    if (raw == null) return null;
    final id = int.tryParse('$raw');
    return (id == null || id <= 0) ? null : id;
  }

  // ---------------------------------------------------------------------------
  // Provider holds (booking created with deferCarltonPayment = true)
  // ---------------------------------------------------------------------------
  Future<Booking> _createHold(
      BookingRepository repo,
      BookingSession session,
      Flight flight,
      double quotedTotal,
      ) async {
    final source = flight.source.toLowerCase();
    if (source.contains('amadeus')) {
      return _createAmadeusHold(repo, session, flight, quotedTotal);
    }
    if (source.contains('atlas')) {
      return _createAtlasHold(repo, session, flight, quotedTotal);
    }
    if (source.contains('travelport')) {
      return _createTravelportHold(repo, session, flight, quotedTotal);
    }
    throw Exception(
        'Crypto payment is not available for this fare yet. Please choose another payment method.');
  }

  // Copied from CardPaymentScreen so a hold exists before paying.
  Future<Booking> _createAmadeusHold(
      BookingRepository repo,
      BookingSession session,
      Flight flight,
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
      stripePaymentIntentId: '',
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
      deferCarltonPayment: true,
    );
  }

  Future<Booking> _createAtlasHold(
      BookingRepository repo,
      BookingSession session,
      Flight flight,
      double quotedTotal,
      ) async {
    final routingIdentifier = flight.bookingKey ??
        flight.providerOfferId ??
        (throw Exception('Missing Atlas routing identifier.'));

    final first =
    session.passengers.isNotEmpty ? session.passengers.first : null;
    final contactName = first != null
        ? '${first.lastName}/${first.firstName}'
        : session.contactEmail ?? 'Customer';

    return repo.createAtlasBooking(
      routingIdentifier: routingIdentifier,
      passengers: session.passengers,
      contactName: contactName,
      contactEmail: session.contactEmail ?? '',
      contactPhone: _formatAtlasPhone(session.contactPhone ?? ''),
      bookingClass: 'Economy',
      quotedTotal: quotedTotal,
      flightSnapshotJson: jsonEncode(flight.toJson()),
      isGuest: false,
      deferCarltonPayment: true,
    );
  }

  Future<Booking> _createTravelportHold(
      BookingRepository repo,
      BookingSession session,
      Flight flight,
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
      isGuest: false,
      deferCarltonPayment: true,
    );
  }

  // Same phone formatting as payment_processing_screen (Atlas needs it).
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

  void _storeBooking(BookingSession session, Booking booking) {
    session.pnr = booking.pnr.isEmpty ? null : booking.pnr;
    session.bookingReference = session.pnr;
    session.bookingStatus = booking.status;
    session.currency = booking.currency;
    session.bookingId = booking.id;
  }

  // ---------------------------------------------------------------------------
  // WebView navigation: CoinGate redirects to the web success/cancel URLs.
  // We intercept them (localhost:5173 is not reachable from the phone anyway).
  // ---------------------------------------------------------------------------
  NavigationDecision _onNavigation(NavigationRequest request) {
    final url = request.url;
    if (url.contains('cryptoBookingId')) {
      _checkStatus(manual: true);
      return NavigationDecision.prevent;
    }
    if (url.contains('flight-payment-declined')) {
      _fail('Crypto payment was cancelled.');
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  // ---------------------------------------------------------------------------
  // Verify / polling
  // ---------------------------------------------------------------------------
  void _startPolling() {
    _pollStartedAt = DateTime.now();
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      final started = _pollStartedAt;
      if (started != null &&
          DateTime.now().difference(started) > _maxPollDuration) {
        _fail('The payment window expired. Please try again.');
        return;
      }
      _checkStatus();
    });
  }

  Future<void> _checkStatus({bool manual = false}) async {
    if (_checking || _done || _bookingId == null) return;
    _checking = true;
    if (manual && mounted) setState(() => _confirming = true);

    try {
      final apiClient = getIt<ApiClient>();
      // Finalizing the booking on the server can take a while (ticketing).
      final response = await apiClient.get<dynamic>(
        '/payment/coingate/verify/$_bookingId',
        receiveTimeout: const Duration(seconds: 90),
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final status = (data['status'] as String?) ?? 'Pending';

      if (status == 'Paid') {
        _onPaid(data);
      } else if (status == 'Failed') {
        _fail('Crypto payment failed or expired.');
      }
      // Pending / Processing -> keep polling
    } catch (_) {
      // Network hiccup or still processing -> keep polling
    } finally {
      _checking = false;
      if (manual && mounted && !_done) setState(() => _confirming = false);
    }
  }

  void _onPaid(Map<String, dynamic> data) {
    if (_done) return;
    _done = true;
    _pollTimer?.cancel();

    final session = getIt<BookingSession>();
    final booking = data['booking'] is Map
        ? Map<String, dynamic>.from(data['booking'] as Map)
        : const <String, dynamic>{};

    final displayPnr = ((data['displayPnr'] as String?) ?? '').trim();
    final reference = ((booking['bookingReference'] as String?) ?? '').trim();

    session.pnr = displayPnr.isNotEmpty ? displayPnr : null;
    session.bookingReference = reference.isNotEmpty ? reference : session.pnr;
    session.bookingStatus = (booking['status'] as String?) ?? 'Confirmed';
    session.paymentMethod = 'crypto';
    if (booking['currency'] is String) {
      session.currency = booking['currency'] as String;
    }

    if (!mounted) return;
    context.go('/booking/confirmation');
  }

  void _fail(String message) {
    if (_done) return;
    _pollTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _error = message;
      _webController = null;
      _confirming = false;
    });
  }

  String _readError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is String) {
        return data['error'] as String;
      }
      return 'Network error. Please check your connection and try again.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pay with Crypto')),
      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text('Preparing crypto payment...'),
              ],
            ),
          ),
        )
            : _error != null
            ? _buildErrorView()
            : _buildWebView(),
      ),
    );
  }

  Widget _buildWebView() {
    final controller = _webController;
    if (controller == null) return const SizedBox.shrink();

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              WebViewWidget(controller: controller),
              if (_confirming)
                Container(
                  color: Colors.white.withValues(alpha: 0.9),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppColors.primary),
                        SizedBox(height: 16),
                        Text('Confirming your payment...'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: PrimaryButton(
            label: 'I have completed the payment',
            onPressed: _confirming ? null : () => _checkStatus(manual: true),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorView() {
    final session = getIt<BookingSession>();
    final price = session.totalPriceWithTaxes;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.error, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('£${price.toStringAsFixed(2)}', style: AppTextStyles.h4),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Retry', onPressed: _start),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Back to payment method'),
            ),
          ],
        ),
      ),
    );
  }
}