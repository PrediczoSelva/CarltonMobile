import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../booking/domain/entities/booking_session.dart';
import '../../../payment/presentation/screens/coingate_checkout_screen.dart';
import '../../data/repositories/car_repository.dart';
import '../../domain/entities/car_search_criteria.dart';
import '../../domain/entities/car_vehicle.dart';
import '../utils/car_payment_formatters.dart';

enum _PayMethod { card, crypto }

class CarPaymentScreen extends StatefulWidget {
  const CarPaymentScreen({
    super.key,
    this.car,
    this.criteria,
    this.total,
    this.extras = const [],
    this.guest = const {},
  });

  final CarVehicle? car;
  final CarSearchCriteria? criteria;
  final double? total;
  final List<String> extras;
  final Map<String, String> guest;

  @override
  State<CarPaymentScreen> createState() => _CarPaymentScreenState();
}

class _CarPaymentScreenState extends State<CarPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _nameController = TextEditingController();
  final _repository = getIt<CarRepository>();
  bool _isProcessing = false;
  String? _processingNote;
  _PayMethod _method = _PayMethod.card;

  final String _bookingReference = _generateReference();

  CoinGateCheckoutResult? _paidCrypto;

  static String _generateReference() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    final suffix =
    List.generate(8, (_) => chars[random.nextInt(chars.length)]).join();
    return 'CL-CH-$suffix';
  }
  bool _bookingConfirmed = false;
  String? _errorMessage;
  String? _paidPaymentIntentId;
  String? _paymentLast4;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.total ?? 0;
    final isCrypto = _method == _PayMethod.crypto;
    final retryOnly = _paidCrypto != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Text('Secure payment', style: AppTextStyles.h3),
            const SizedBox(height: 6),
            Text('Complete your car rental reservation securely.',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            _buildBookingSummary(total),
            const SizedBox(height: 16),
            SegmentedButton<_PayMethod>(
              segments: const [
                ButtonSegment(
                  value: _PayMethod.card,
                  icon: Icon(Icons.credit_card),
                  label: Text('Card'),
                ),
                ButtonSegment(
                  value: _PayMethod.crypto,
                  icon: Icon(Icons.currency_bitcoin),
                  label: Text('Crypto'),
                ),
              ],
              selected: {_method},
              onSelectionChanged: (_isProcessing || retryOnly)
                  ? null
                  : (selection) => setState(() => _method = selection.first),
            ),
            const SizedBox(height: 16),
            if (retryOnly)
              _buildPaymentReceivedInfo()
            else if (isCrypto)
              _buildCryptoInfo()
            else
              _buildCardForm(),
            const SizedBox(height: 20),
            PrimaryButton(
              label: retryOnly
                  ? 'Retry booking (payment received)'
                  : isCrypto
                  ? 'Pay £${total.toStringAsFixed(2)} with Crypto'
                  : 'Pay £${total.toStringAsFixed(2)}',
              isLoading: _isProcessing,
              onPressed: _pay,
            ),
            if (_processingNote != null) ...[
              const SizedBox(height: 12),
              Text(
                _processingNote!,
                style: AppTextStyles.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentReceivedInfo() {
    return Card(
      color: AppColors.info.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: AppColors.info),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Your crypto payment was received, but the booking could not '
                    'be confirmed yet. Tap the button below to try again. You '
                    'will not be charged twice.',
                style: AppTextStyles.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCryptoInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.currency_bitcoin, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pay with cryptocurrency', style: AppTextStyles.h4),
                  const SizedBox(height: 6),
                  Text(
                    'You will be taken to a secure CoinGate page to choose your '
                        'coin and complete the payment.',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Card details', style: AppTextStyles.h4),
            const SizedBox(height: 14),
            _field(
              _nameController,
              'Name on card',
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            _field(
              _cardNumberController,
              'Card number',
              keyboardType: TextInputType.number,
              formatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(19),
              ],
              validator: _validateCardNumber,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _field(
                    _expiryController,
                    'Expiry (MM/YY)',
                    keyboardType: TextInputType.number,
                    formatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')),
                      LengthLimitingTextInputFormatter(5),
                    ],
                    validator: _validateExpiry,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _field(
                    _cvvController,
                    'CVV',
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    formatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    validator: (value) {
                      if (value == null || value.length < 3) {
                        return 'Enter CVV';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.lock_outline,
                    size: 18, color: AppColors.success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your payment details are encrypted and secure.',
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ],
            ),
          ],
    return PopScope<Object?>(
      canPop: _paidPaymentIntentId == null || _bookingConfirmed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _paidPaymentIntentId != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Your card payment has completed. Retry booking confirmation before leaving.',
              ),
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Payment')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Text('Secure payment', style: AppTextStyles.h3),
              const SizedBox(height: 6),
              Text('Complete your car rental reservation securely.',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              _buildBookingSummary(total),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Card details', style: AppTextStyles.h4),
                      const SizedBox(height: 14),
                      _field(
                        _nameController,
                        'Name on card',
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 12),
                      _field(
                        _cardNumberController,
                        'Card number',
                        keyboardType: TextInputType.number,
                        formatters: [CardNumberInputFormatter()],
                        validator: _validateCardNumber,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _field(
                              _expiryController,
                              'Expiry (MM/YY)',
                              keyboardType: TextInputType.number,
                              formatters: [CardExpiryInputFormatter()],
                              validator: _validateExpiry,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _field(
                              _cvvController,
                              'CVV',
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              formatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              validator: (value) {
                                if (value == null || value.length < 3) {
                                  return 'Enter CVV';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.lock_outline,
                              size: 18, color: AppColors.success),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Your payment details are encrypted and secure.',
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: _paidPaymentIntentId == null
                    ? 'Pay £${total.toStringAsFixed(2)}'
                    : 'Retry booking confirmation',
                isLoading: _isProcessing,
                onPressed: _pay,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
      TextEditingController controller,
      String label, {
        TextInputType? keyboardType,
        List<TextInputFormatter>? formatters,
        String? Function(String?)? validator,
        bool obscureText = false,
        TextCapitalization textCapitalization = TextCapitalization.none,
      }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: formatters,
      obscureText: obscureText,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(labelText: label),
      validator: validator ??
              (value) =>
          value == null || value.trim().isEmpty ? 'Enter $label' : null,
    );
  }

  Widget _buildBookingSummary(double total) {
    final car = widget.car;
    final days = widget.criteria?.rentalDays ?? 1;
    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Order summary', style: AppTextStyles.h4),
            const SizedBox(height: 10),
            if (car != null) ...[
              Text(car.name,
                  style: AppTextStyles.bodyLarge
                      .copyWith(fontWeight: FontWeight.w600)),
              Text('$days day${days == 1 ? '' : 's'} · ${car.companyName}',
                  style: AppTextStyles.bodySmall),
            ],
            if (widget.extras.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Extras: ${widget.extras.join(', ')}',
                  style: AppTextStyles.bodySmall),
            ],
            const Divider(height: 24),
            Row(
              children: [
                Text('Total to pay', style: AppTextStyles.h4),
                const Spacer(),
                Text('£${total.toStringAsFixed(2)}',
                    style: AppTextStyles.price),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _validateCardNumber(String? value) {
    final number = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (number.length != 16) return 'Enter a valid 16-digit card number';
    var sum = 0;
    var alternate = false;
    for (var i = number.length - 1; i >= 0; i--) {
      var digit = int.tryParse(number[i]);
      if (digit == null) return 'Enter a valid card number';
      if (alternate) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      alternate = !alternate;
    }
    return sum % 10 == 0 ? null : 'Enter a valid card number';
  }

  String? _validateExpiry(String? value) {
    final expiry = value?.trim() ?? '';
    if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(expiry)) return 'Use MM/YY';
    final month = int.tryParse(expiry.substring(0, 2));
    final year = int.tryParse(expiry.substring(3, 5));
    if (month == null || year == null || month < 1 || month > 12) {
      return 'Invalid expiry';
    }
    final now = DateTime.now();
    if (year < now.year % 100 ||
        (year == now.year % 100 && month < now.month)) {
      return 'Card has expired';
    }
    return null;
  }

  Future<void> _pay() async {
    final paid = _paidCrypto;
    if (paid != null) {
      await _completeCryptoBooking(paid);
      return;
    }

    if (_method == _PayMethod.crypto) {
      await _payWithCrypto();
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isProcessing = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final session = getIt<BookingSession>();
    session.paymentMethod = 'card';
    session.bookingReference = null; // confirmation then makes its own CAR-… ref
    await context.push('/car-search/confirmation', extra: {
      'car': widget.car,
      'criteria': widget.criteria,
      'total': widget.total,
      'extras': widget.extras,
      'guest': widget.guest,
      'last4': _cardNumberController.text
          .substring(_cardNumberController.text.length - 4),
    });
    if (mounted) setState(() => _isProcessing = false);
  }

  Future<void> _payWithCrypto() async {
    final total = widget.total ?? 0;
    if (total < 0.50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('The amount is too low for a crypto payment.')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    final car = widget.car;
    final summary =
    car == null ? 'Carlton car rental' : 'Carlton car rental (${car.name})';

    final result = await Navigator.of(context).push<CoinGateCheckoutResult>(
      MaterialPageRoute(
        builder: (_) => CoinGateCheckoutScreen(
          amount: total,
          summary: summary,
          referencePrefix: 'car',
        ),
      ),
    );
    if (!mounted) return;

    if (result == null) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crypto payment was not completed.')),
      );
      return;
    }

    _paidCrypto = result;
    await _completeCryptoBooking(result);
  }

  Future<void> _completeCryptoBooking(CoinGateCheckoutResult paid) async {
    setState(() {
      _isProcessing = true;
      _processingNote = 'Confirming your payment…';
    });

    try {
      final saved = await _createBookingWithRetry(_buildBookingPayload(paid));
      if (!mounted) return;

      final session = getIt<BookingSession>();
      session.paymentMethod = 'crypto';
      final reference = saved['reference']?.toString();
      session.bookingReference =
      (reference == null || reference.isEmpty) ? _bookingReference : reference;

      if (saved['supplierBookingPending'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Payment received. The rental company has not confirmed the '
                    'reservation yet, our team will follow up.'),
            duration: Duration(seconds: 6),
          ),
        );
      }

      _paidCrypto = null;
      await context.push('/car-search/confirmation', extra: {
        'car': widget.car,
        'criteria': widget.criteria,
        'total': widget.total,
        'extras': widget.extras,
        'guest': widget.guest,
      });
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _processingNote = null;
        });
      }
    }
  }


  Future<Map<String, dynamic>> _createBookingWithRetry(
      Map<String, dynamic> payload) async {
    const maxAttempts = 6;
    for (var attempt = 1;; attempt++) {
      try {
        return await getIt<CarRepository>().createBooking(payload);
      } catch (e) {
        final message = e.toString().replaceFirst('Exception: ', '');
        final stillPending =
        message.toLowerCase().contains('not been completed');
        if (!stillPending || attempt >= maxAttempts) {
          throw Exception(message);
        }
        await Future<void>.delayed(const Duration(seconds: 5));
        if (!mounted) throw Exception('Cancelled.');
      }
    }
  }

  String _guestValue(List<String> keys) {
    for (final key in keys) {
      final value = widget.guest[key]?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return '';
  }

  Map<String, dynamic> _buildBookingPayload(CoinGateCheckoutResult paid) {
    final car = widget.car;
    final criteria = widget.criteria;
    final dateFormat = DateFormat('yyyy-MM-dd');

    final total = double.parse((widget.total ?? 0).toStringAsFixed(2));

    var firstName = _guestValue(['firstName', 'first_name', 'firstname']);
    var lastName = _guestValue(['lastName', 'last_name', 'lastname']);
    if (firstName.isEmpty && lastName.isEmpty) {
      final parts = _guestValue(['name', 'fullName', 'full_name'])
          .split(' ')
          .where((p) => p.isNotEmpty)
          .toList();
      if (parts.isNotEmpty) {
        firstName = parts.first;
        lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
      }
    }

    final pickup = criteria?.pickupLocation ?? '';
    final sameDropoff = criteria?.sameDropoff ?? true;
    final dropoff = sameDropoff ? pickup : (criteria?.dropoffLocation ?? pickup);

    return {
      'reference': _bookingReference,
      'paymentMethod': 'crypto',
      'coinGateOrderId': paid.orderId,
      'total': total,
      'currency': 'GBP',
      'bookedAt': DateTime.now().toUtc().toIso8601String(),
      'vehicle': {
        'id': car?.id.toString() ?? '',
        'name': car?.name ?? '',
      },
      'company': {'name': car?.companyName ?? ''},
      'rentalDays': criteria?.rentalDays ?? 1,
      'searchParams': {
        'pickupLocation': pickup,
        'dropoffLocation': dropoff,
        'sameDropoff': sameDropoff,
        if (criteria != null) 'pickupDate': dateFormat.format(criteria.pickupDate),
        if (criteria != null) 'returnDate': dateFormat.format(criteria.returnDate),
        'pickupTime': criteria?.pickupTime,
        'returnTime': criteria?.returnTime,
        'driverAge': criteria?.driverAge,
      },
      'pickupLocation': {'name': pickup, 'city': pickup},
      'dropoffLocation': {'name': dropoff, 'city': dropoff},
      'leadDriver': {
        'firstName': firstName,
        'lastName': lastName,
        'email': _guestValue(['email']),
        'phone': _guestValue(['phone', 'mobile', 'phoneNumber']),
      },
      'extras': widget.extras
          .map((name) => {
        'id': name,
        'name': name,
        'price': 0,
        'quantity': 1,
      })
          .toList(),
    };
  }
}
    final car = widget.car;
    final criteria = widget.criteria;
    if (car == null || criteria == null) {
      setState(() {
        _errorMessage = 'Car booking details are missing. Please try again.';
      });
      return;
    }
    if (_paidPaymentIntentId == null && Stripe.publishableKey.isEmpty) {
      setState(() {
        _errorMessage = 'Card payments are not configured on this device.';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      var paymentIntentId = _paidPaymentIntentId;
      if (paymentIntentId == null) {
        final clientSecret = await _repository.createPaymentIntent(
          vehicleId: car.id,
          amount: widget.total ?? car.dailyPrice * criteria.rentalDays,
          guestEmail: widget.guest['email'] ?? '',
        );
        final cardNumber =
            _cardNumberController.text.replaceAll(RegExp(r'\D'), '');
        final expiry = _expiryController.text.split('/');
        await Stripe.instance.dangerouslyUpdateCardDetails(
          CardDetails(
            number: cardNumber,
            expirationMonth: int.parse(expiry[0]),
            expirationYear: 2000 + int.parse(expiry[1]),
            cvc: _cvvController.text,
          ),
        );
        final paymentIntent = await Stripe.instance.confirmPayment(
          paymentIntentClientSecret: clientSecret,
          data: PaymentMethodParams.card(
            paymentMethodData: PaymentMethodData(
              billingDetails: BillingDetails(
                name: _nameController.text.trim(),
                email: widget.guest['email'],
                phone: widget.guest['phone'],
              ),
            ),
          ),
        );
        if (paymentIntent.status != PaymentIntentsStatus.Succeeded) {
          throw StateError('Card payment was not completed.');
        }
        paymentIntentId = paymentIntent.id;
        if (mounted) {
          setState(() {
            _paymentLast4 = cardNumber.substring(cardNumber.length - 4);
            _paidPaymentIntentId = paymentIntentId;
          });
        }
      }

      final booking = await _repository.createBooking(
        _bookingRequest(car, criteria, paymentIntentId),
      );
      if (!mounted) return;
      setState(() => _bookingConfirmed = true);
      context.push(
        '/car-search/confirmation',
        extra: {
          'booking': booking,
          'last4': _paymentLast4,
        },
      );
    } on StripeException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.error.localizedMessage ??
              error.error.message ??
              'Card payment could not be completed.';
        });
      }
    } catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Exception: ', '');
        setState(() {
          _errorMessage = _paidPaymentIntentId == null
              ? message
              : 'Payment succeeded, but booking confirmation failed. Retry to finish without paying again. Payment reference: $_paidPaymentIntentId. $message';
        });
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Map<String, dynamic> _bookingRequest(
    CarVehicle car,
    CarSearchCriteria criteria,
    String paymentIntentId,
  ) {
    final pickupDate = _date(criteria.pickupDate);
    final returnDate = _date(criteria.returnDate);
    final total = widget.total ?? car.dailyPrice * criteria.rentalDays;
    final companyId =
        car.companyId.isNotEmpty ? car.companyId : car.companyName;
    final company = {
      'id': companyId,
      'name': car.companyName,
      'logo': '',
      'rating': car.rating,
      'reviewCount': car.reviewCount,
    };

    return {
      'vehicle': {
        'id': car.id,
        'name': car.name,
        'category': car.category,
        'companyId': companyId,
        'travelAgentId': '',
        'images': car.images,
        'specs': {
          'seats': car.seats,
          'doors': car.doors,
          'transmission': car.transmission,
          'fuelType': car.fuelType,
          'airConditioning': car.airConditioning,
          'unlimitedMileage': car.unlimitedMileage,
          'freeCancellation': car.freeCancellation,
        },
        'dailyPrice': car.dailyPrice,
        'rating': car.rating,
        'reviewCount': car.reviewCount,
        'mileagePolicy': car.mileagePolicy,
        'includedFeatures': car.includedFeatures,
      },
      'company': company,
      'searchParams': {
        'pickupLocation': criteria.pickupLocation,
        'dropoffLocation': criteria.dropoffLocation,
        'sameDropoff': criteria.sameDropoff,
        'pickupDate': pickupDate,
        'returnDate': returnDate,
        'pickupTime': criteria.pickupTime,
        'returnTime': criteria.returnTime,
        'driverAge': criteria.driverAge,
        if (criteria.promoCode?.trim().isNotEmpty == true)
          'promoCode': criteria.promoCode,
      },
      'pickupLocation': criteria.pickupLocation,
      'dropoffLocation': criteria.dropoffLocation,
      'pickupDate': pickupDate,
      'dropoffDate': returnDate,
      'rentalDays': criteria.rentalDays,
      'extras': widget.extras
          .map(
            (name) => {
              'name': name,
              'quantity': 1,
              'priceType': 'per_day',
              'currency': 'GBP',
            },
          )
          .toList(growable: false),
      'leadDriver': {
        'title': widget.guest['title'],
        'firstName': widget.guest['firstName'],
        'lastName': widget.guest['lastName'],
        'email': widget.guest['email'],
        'phone': widget.guest['phone'],
      },
      'additionalDriver': null,
      'emergencyContact': {
        'name': '',
        'phone': '',
        'relationship': '',
      },
      'specialRequests': '',
      'subtotal': total,
      'taxes': 0,
      'discount': 0,
      'total': total,
      'paymentIntentId': paymentIntentId,
      'paymentMethod': 'card',
      'currency': 'GBP',
      'bookedAt': DateTime.now().toIso8601String(),
    };
  }

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
