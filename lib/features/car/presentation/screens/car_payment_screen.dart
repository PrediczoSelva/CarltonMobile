import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/repositories/car_repository.dart';
import '../../domain/entities/car_search_criteria.dart';
import '../../domain/entities/car_vehicle.dart';
import '../utils/car_payment_formatters.dart';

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
    if (!(_formKey.currentState?.validate() ?? false)) return;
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
