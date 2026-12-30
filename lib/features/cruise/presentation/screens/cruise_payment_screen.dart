import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:go_router/go_router.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Choose payment method', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            Text(
              '${_session.cruise?.title ?? 'Cruise'} · ${_session.guests} guest(s)',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Total: £${_session.totalPrice.toStringAsFixed(2)}',
              style: AppTextStyles.price,
            ),
            const SizedBox(height: 20),
            RadioGroup<String>(
              groupValue: _method,
              onChanged: (selected) {
                if (_busy || selected == null) return;
                setState(() {
                  _method = selected;
                  _error = null;
                  _waitingFor = null;
                });
              },
              child: Column(
                children: [
                  _methodTile('stripe', 'Card', Icons.credit_card),
                  _methodTile('paypal', 'PayPal', Icons.account_balance_wallet),
                  _methodTile('barclaycard', 'Barclaycard', Icons.payment),
                  _methodTile('superpay', 'SuperPay', Icons.account_balance),
                  _methodTile('crypto', 'Cryptocurrency (CoinGate)',
                      Icons.currency_bitcoin),
                  _methodTile('wallet', 'Carlton Wallet', Icons.wallet),
                ],
              ),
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

  Widget _methodTile(String value, String label, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: RadioListTile<String>(
        value: value,
        secondary: Icon(icon),
        title: Text(label),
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
