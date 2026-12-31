import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/repositories/cruise_booking_repository.dart';
import '../../domain/entities/cruise_booking_session.dart';
import 'cruise_booking_flow.dart';

class CruisePaymentScreen extends StatefulWidget {
  const CruisePaymentScreen({super.key});

  @override
  State<CruisePaymentScreen> createState() => _CruisePaymentScreenState();
}

class _CruisePaymentScreenState extends State<CruisePaymentScreen> {
  final _session = getIt<CruiseBookingSession>();
  String _method = 'stripe';
  bool _busy = false;
  String? _error;
  String? _waitingFor;

  Future<void> _pay() async {
    if (_session.cruise == null || _session.cabin == null) {
      setState(() => _error = 'Select a sailing and cabin before payment.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _waitingFor = null;
    });

    try {
      switch (_method) {
        case 'stripe':
          await _payWithStripe();
          break;
        case 'paypal':
          final response =
              await getIt<CruiseBookingRepository>().createPayPalOrder(
            amount: _session.totalPrice,
            summary: 'Cruise booking: ${_session.cruise!.title}',
          );
          _session.paypalOrderId = response['orderId']?.toString();
          await _startExternalPayment(provider: 'PayPal', response: response);
          break;
        case 'barclaycard':
          if (mounted) {
            setState(() => _busy = false);
            await context.push('/cruises/booking/barclaycard');
          }
          break;
        case 'superpay':
          final response = await getIt<CruiseBookingRepository>()
              .createSuperPaySession(_session.totalPrice);
          _session.superPaySessionId = response['sessionId']?.toString();
          await _startExternalPayment(
            provider: 'SuperPay',
            response: response,
          );
          break;
        case 'crypto':
          final response = await getIt<CruiseBookingRepository>()
              .createCoinGateOrder(_session.totalPrice);
          _session.coinGateOrderId = response['orderId']?.toString();
          await _startExternalPayment(
            provider: 'CoinGate',
            response: response,
          );
          break;
        case 'wallet':
          _session.payWithWallet = true;
          await completeCruiseBooking(paymentMethod: 'wallet');
          if (mounted) context.go('/cruises/booking/confirmation');
          break;
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
          _busy = false;
        });
      }
    }
  }

  Future<void> _payWithStripe() async {
    if (Stripe.publishableKey.isEmpty) {
      throw StateError('Card payments are not configured on this device.');
    }
    final cruise = _session.cruise!;
    final response = await getIt<CruiseBookingRepository>().createPaymentIntent(
      cruiseId: cruise.id,
      selectedDate: _session.sailing?.dateFrom ?? _session.selectedDate,
      sailingDateRef: _session.sailing?.dateRef ?? _session.selectedDate,
      cabinGradeId: _session.cabin!.id,
      amount: _session.totalPrice,
      guestEmail: _session.guestDetails.email,
    );
    final clientSecret = response['clientSecret']?.toString();
    if (clientSecret == null || clientSecret.isEmpty) {
      throw const FormatException(
          'Card payment setup returned no client secret.');
    }

    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: clientSecret,
        merchantDisplayName: 'Carlton Leisure',
      ),
    );
    await Stripe.instance.presentPaymentSheet();
    _session.stripePaymentIntentId = clientSecret.split('_secret_').first;
    await completeCruiseBooking(paymentMethod: 'stripe');
    if (mounted) context.go('/cruises/booking/confirmation');
  }

  Future<void> _startExternalPayment({
    required String provider,
    required Map<String, dynamic> response,
  }) async {
    final paymentUrl =
        response['approvalUrl'] ?? response['paymentUrl'] ?? response['url'];
    if (paymentUrl is! String || paymentUrl.isEmpty) {
      throw FormatException('$provider did not return a payment link.');
    }
    final uri = Uri.tryParse(paymentUrl);
    if (uri == null ||
        !{'https', 'http'}.contains(uri.scheme.toLowerCase()) ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('Could not open $provider. Please try again.');
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _waitingFor = provider;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cruise = _session.cruise;
    final cabin = _session.cabin;
    final guests = _session.guests;
    final cabinSubtotal = (cabin?.pricePerPerson ?? 0) * guests;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Review your cruise', style: AppTextStyles.h3),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cruise Order Summary', style: AppTextStyles.h4),
                    const Divider(height: 24),
                    _summaryRow(
                      'Cruise',
                      cruise?.title ?? 'Cruise',
                    ),
                    if (cruise?.cruiseLine.isNotEmpty == true)
                      _summaryRow('Cruise line', cruise!.cruiseLine),
                    if (cruise?.shipName.isNotEmpty == true)
                      _summaryRow('Ship', cruise!.shipName),
                    _summaryRow('Sailing date', _formattedSailingDate()),
                    if (cruise?.departurePort.isNotEmpty == true)
                      _summaryRow('Departure port', cruise!.departurePort),
                    _summaryRow(
                      'Cabin',
                      cabin == null
                          ? 'Not selected'
                          : '${cabin.name} (${cabin.categoryCode})',
                    ),
                    _summaryRow('Guests', '$guests'),
                    _summaryRow(
                      'Lead guest',
                      '${_session.guestDetails.leadFirstName} '
                              '${_session.guestDetails.leadLastName}'
                          .trim(),
                    ),
                    const Divider(height: 24),
                    _summaryRow(
                      'Cabin subtotal ($guests guests)',
                      '£${cabinSubtotal.toStringAsFixed(2)}',
                    ),
                    for (final addon in _session.selectedAddons)
                      _summaryRow(
                        '${addon.title} ($guests guests)',
                        '£${(addon.pricePerPerson * guests).toStringAsFixed(2)}',
                      ),
                    const Divider(height: 24),
                    _summaryRow(
                      'Total',
                      '£${_session.totalPrice.toStringAsFixed(2)}',
                      isTotal: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Choose payment method', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            Text(
              'Select how you would like to pay.',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 20),
            _methodTile(
              'stripe',
              'Card',
              'Pay securely by credit or debit card.',
              Icons.credit_card,
            ),
            _methodTile(
              'paypal',
              'PayPal',
              'Continue securely with PayPal.',
              Icons.account_balance_wallet,
            ),
            _methodTile(
              'barclaycard',
              'Barclaycard',
              'Pay using Barclaycard.',
              Icons.payment,
            ),
            _methodTile(
              'superpay',
              'SuperPay',
              'Continue securely with SuperPay.',
              Icons.account_balance,
            ),
            _methodTile(
              'crypto',
              'Cryptocurrency (CoinGate)',
              'Pay with supported cryptocurrencies.',
              Icons.currency_bitcoin,
            ),
            _methodTile(
              'wallet',
              'Carlton Wallet',
              'Pay using your Carlton Wallet balance.',
              Icons.wallet,
            ),
            if (_waitingFor != null) ...[
              const SizedBox(height: 12),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Complete your payment with $_waitingFor, then return to Carlton Leisure to confirm your booking.',
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: _busy
                  ? 'Processing...'
                  : 'Pay £${_session.totalPrice.toStringAsFixed(2)}',
              onPressed: _busy || _waitingFor != null ? null : _pay,
            ),
          ],
        ),
      ),
    );
  }

  String _formattedSailingDate() {
    final date = _session.sailing?.dateFrom ?? _session.selectedDate;
    final parsed = DateTime.tryParse(date);
    return parsed == null ? date : DateFormat('d MMM yyyy').format(parsed);
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool isTotal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: isTotal
                  ? AppTextStyles.bodyLarge
                      .copyWith(fontWeight: FontWeight.w700)
                  : AppTextStyles.bodyMedium,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: isTotal
                  ? AppTextStyles.price
                  : AppTextStyles.bodyMedium
                      .copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _methodTile(
    String value,
    String label,
    String description,
    IconData icon,
  ) {
    final selected = _method == value;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).dividerColor,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: _busy
            ? null
            : () {
                setState(() {
                  _method = value;
                  _error = null;
                  _waitingFor = null;
                });
              },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: selected ? AppColors.primary : null),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTextStyles.bodyLarge),
                    const SizedBox(height: 3),
                    Text(description, style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? Theme.of(context).colorScheme.primary : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CruisePaymentReturnScreen extends StatefulWidget {
  const CruisePaymentReturnScreen({super.key, required this.uri});

  final Uri uri;

  @override
  State<CruisePaymentReturnScreen> createState() =>
      _CruisePaymentReturnScreenState();
}

class _CruisePaymentReturnScreenState extends State<CruisePaymentReturnScreen> {
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleReturn());
  }

  Future<void> _handleReturn() async {
    final session = getIt<CruiseBookingSession>();
    final provider = widget.uri.queryParameters['provider'];
    try {
      if (provider == 'barclaycard') {
        final error = widget.uri.queryParameters['error'];
        final paymentId = widget.uri.queryParameters['paymentId'];
        if (error != null || paymentId == null || paymentId.isEmpty) {
          throw StateError(error ?? 'Barclaycard payment was not completed.');
        }
        await completeCruiseBooking(
          paymentMethod: 'barclaycard',
          paymentReference: paymentId,
        );
      } else if (provider == 'superpay') {
        final sessionId = session.superPaySessionId;
        if (sessionId == null || sessionId.isEmpty) {
          throw StateError(
              'SuperPay session is missing. Please restart payment.');
        }
        final status =
            await getIt<CruiseBookingRepository>().getSuperPayStatus(sessionId);
        if (status['transactionStatus']?.toString() != 'PaymentSuccess') {
          throw StateError('SuperPay has not confirmed this payment.');
        }
        await completeCruiseBooking(paymentMethod: 'superpay');
      } else if (provider == 'coingate') {
        if (session.coinGateOrderId == null) {
          throw StateError(
              'CoinGate order is missing. Please restart payment.');
        }
        await completeCruiseBooking(paymentMethod: 'crypto');
      } else {
        final orderId =
            widget.uri.queryParameters['token'] ?? session.paypalOrderId;
        if (orderId == null || orderId.isEmpty) {
          throw StateError('PayPal payment was cancelled or not completed.');
        }
        final captured =
            await getIt<CruiseBookingRepository>().capturePayPalOrder(orderId);
        session.paypalOrderId = orderId;
        session.paypalCaptureId = captured['captureId']?.toString();
        await completeCruiseBooking(paymentMethod: 'paypal');
      }
      if (mounted) context.go('/cruises/booking/confirmation');
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment status')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _loading
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Verifying payment and confirming booking...'),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline,
                        color: AppColors.error, size: 44),
                    const SizedBox(height: 12),
                    Text(_error ?? 'Payment could not be verified.'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go('/cruises/booking/payment'),
                      child: const Text('Return to payment options'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
