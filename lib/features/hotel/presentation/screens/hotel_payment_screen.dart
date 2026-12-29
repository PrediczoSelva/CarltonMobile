import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_stripe/flutter_stripe.dart' hide Card;
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../booking/domain/entities/booking_session.dart';
import '../../data/repositories/hotel_repository.dart';

class HotelPaymentScreen extends StatefulWidget {
  const HotelPaymentScreen({super.key});

  @override
  State<HotelPaymentScreen> createState() => _HotelPaymentScreenState();
}

class _HotelPaymentScreenState extends State<HotelPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumber = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _cardholder = TextEditingController();
  final _session = getIt<BookingSession>();
  final _repository = getIt<HotelRepository>();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _cardNumber.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _cardholder.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'Enter $label' : null;

  String? _cardNumberValidator(String? value) {
    final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.isEmpty) return 'Enter card number';
    if (digits.length < 13 || digits.length > 19 || !_luhnCheck(digits)) {
      return 'Enter a valid card number';
    }
    return null;
  }

  String? _expiryValidator(String? value) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(text)) {
      return 'Use MM/YY format';
    }
    final month = int.tryParse(text.substring(0, 2)) ?? 0;
    final year = int.tryParse(text.substring(3, 5)) ?? 0;
    final now = DateTime.now();
    if (month < 1 ||
        month > 12 ||
        year < now.year % 100 ||
        (year == now.year % 100 && month < now.month)) {
      return 'Enter a valid expiry date';
    }
    return null;
  }

  bool _luhnCheck(String number) {
    var sum = 0;
    var alternate = false;
    for (var i = number.length - 1; i >= 0; i--) {
      var digit = int.parse(number[i]);
      if (alternate) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }

  Future<void> _confirmPayment() async {
    final alreadyPaid = _session.hotelPaymentIntentId?.isNotEmpty == true;
    if (!alreadyPaid && !(_formKey.currentState?.validate() ?? false)) return;
    if (!alreadyPaid && Stripe.publishableKey.isEmpty) {
      setState(
          () => _error = 'Card payments are not configured on this device.');
      return;
    }
    final criteria = _session.hotelSearchCriteria;
    final offer = _session.selectedHotelOffer;
    final hotelId = _session.hotelId;
    final guest = _session.hotelLeadGuest;
    if (criteria == null ||
        offer == null ||
        hotelId == null ||
        guest['country'] == null) {
      setState(() {
        _error =
            'Hotel booking details are missing. Please return and try again.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final verifiedOffer = await _repository.verifyHotelOffer(
        hotelId,
        offer,
        criteria,
        _session.hotelRoomQuantity,
      );
      final total = verifiedOffer.price * _session.hotelRoomQuantity;
      final previousTotal = _session.totalPrice ?? 0;
      if (_session.hotelPaidAmount != null &&
          (_session.hotelPaidAmount! - total).abs() >= 0.01) {
        _session.selectedHotelOffer = verifiedOffer;
        _session.totalPrice = total;
        _session.currency = verifiedOffer.currency;
        setState(() {
          _error =
              'The room price changed after payment. Do not pay again; contact support to resolve the existing payment.';
        });
        return;
      }
      if (_session.hotelPaidAmount == null &&
          (previousTotal - total).abs() >= 0.01) {
        _session.selectedHotelOffer = verifiedOffer;
        _session.totalPrice = total;
        _session.currency = verifiedOffer.currency;
        setState(() {
          _error =
              'The room price has changed. Review the updated total of £${total.toStringAsFixed(2)} and tap Pay again to continue.';
        });
        return;
      }
      _session.selectedHotelOffer = verifiedOffer;
      _session.totalPrice = total;
      _session.currency = verifiedOffer.currency;

      final draftId = await _repository.saveBookingDraft(
        draftSessionId: 'hotel-${DateTime.now().microsecondsSinceEpoch}',
        draftBookingId: _session.hotelDraftBookingId,
        hotelId: hotelId,
        hotelName: _session.hotelName ?? hotelId,
        offer: verifiedOffer,
        criteria: criteria,
        guest: guest,
        additionalGuests: _session.hotelAdditionalGuests,
        total: total,
        roomQuantity: _session.hotelRoomQuantity,
      );
      _session.hotelDraftBookingId = draftId;

      late final String paymentIntentId;
      final existingPaymentIntentId = _session.hotelPaymentIntentId;
      if (existingPaymentIntentId != null) {
        paymentIntentId = existingPaymentIntentId;
      } else {
        final clientSecret = await _repository.createPaymentIntent(
          hotelId: hotelId,
          offerId: verifiedOffer.offerId,
          amount: total,
          currency: verifiedOffer.currency,
          guestEmail: guest['email'] ?? '',
        );
        final expiryParts = _expiry.text.split('/');
        await Stripe.instance.dangerouslyUpdateCardDetails(
          CardDetails(
            number: _cardNumber.text.replaceAll(RegExp(r'\D'), ''),
            expirationMonth: int.parse(expiryParts[0]),
            expirationYear: 2000 + int.parse(expiryParts[1]),
            cvc: _cvv.text,
          ),
        );

        final paymentIntent = await Stripe.instance.confirmPayment(
          paymentIntentClientSecret: clientSecret,
          data: PaymentMethodParams.card(
            paymentMethodData: PaymentMethodData(
              billingDetails: BillingDetails(
                name: _cardholder.text.trim(),
                email: guest['email'],
                phone: guest['phone'],
              ),
            ),
          ),
        );
        if (paymentIntent.status != PaymentIntentsStatus.Succeeded) {
          throw StateError('Card payment was not completed.');
        }

        paymentIntentId = paymentIntent.id;
        _session.hotelPaymentIntentId = paymentIntentId;
        _session.hotelPaidAmount = total;
        _session.stripePaymentIntentId = paymentIntentId;
        _session.hotelPaymentLast4 = _cardNumber.text
            .replaceAll(RegExp(r'\D'), '')
            .substring(
                _cardNumber.text.replaceAll(RegExp(r'\D'), '').length - 4);
        if (mounted) setState(() {});
      }

      _session.paymentMethod = 'card';

      final booking = await _repository.createBooking({
        'hotelId': hotelId,
        'offerId': verifiedOffer.offerId,
        'paymentIntentId': paymentIntentId,
        'paymentMethod': 'card',
        'checkIn': _date(criteria.checkIn),
        'checkOut': _date(criteria.checkOut),
        'adults': criteria.adults,
        'children': criteria.children,
        'rooms': _session.hotelRoomQuantity,
        'guest': {
          'firstName': guest['firstName'],
          'lastName': guest['lastName'],
          'email': guest['email'],
          'phone': guest['phone'],
          'country': guest['country'],
          'additionalGuests': _session.hotelAdditionalGuests,
        },
        'additionalGuests': _session.hotelAdditionalGuests,
        'hotelName': _session.hotelName ?? hotelId,
        'roomName': verifiedOffer.roomName,
        'destination': criteria.destination,
        'expectedAmount': total,
        'currency': verifiedOffer.currency,
        'draftBookingId': draftId,
      });
      _session.hotelBookingConfirmation = booking;
      _session.hotelBookingReference = booking.bookingReference;
      _session.bookingReference = booking.bookingReference;
      _session.bookingStatus = booking.bookingStatus;
      _session.bookingId = booking.id;
      if (mounted) context.push('/hotels/checkout/confirmation');
    } on StripeException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.error.localizedMessage ??
              error.error.message ??
              'Card payment could not be completed.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final total = _session.totalPrice ?? 0;
    final offer = _session.selectedHotelOffer;
    return PopScope<Object?>(
      canPop: _session.hotelPaymentIntentId == null ||
          _session.hotelBookingConfirmation != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _session.hotelPaymentIntentId != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Your card payment has completed. Retry the booking confirmation before leaving.',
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
              Card(
                color: AppColors.primary,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _session.hotelName ?? 'Hotel booking',
                        style: AppTextStyles.bodyLarge
                            .copyWith(color: AppColors.textOnPrimary),
                      ),
                      if (offer != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${offer.roomName} · ${_session.hotelRoomQuantity} room(s)',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.textOnPrimary),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total to pay',
                              style: AppTextStyles.bodyLarge
                                  .copyWith(color: AppColors.textOnPrimary),
                            ),
                          ),
                          Text(
                            '£${total.toStringAsFixed(2)}',
                            style: AppTextStyles.h2
                                .copyWith(color: AppColors.textOnPrimary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Credit or debit card', style: AppTextStyles.h4),
              const SizedBox(height: 8),
              _buildCardFields(),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _error!,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                      if (_session.hotelPaymentIntentId != null) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Your card was charged. Retry uses the same payment; do not start a new hotel booking.',
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _busy
                    ? 'Processing payment...'
                    : 'Pay £${total.toStringAsFixed(2)}',
                onPressed: _busy ? null : _confirmPayment,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardFields() {
    return Column(
      children: [
        TextFormField(
          controller: _cardholder,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.creditCardName],
          decoration: const InputDecoration(labelText: 'Cardholder name'),
          validator: (value) => _required(value, 'cardholder name'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _cardNumber,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.creditCardNumber],
          inputFormatters: [_CardNumberFormatter()],
          decoration: const InputDecoration(labelText: 'Card number'),
          validator: _cardNumberValidator,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _expiry,
                keyboardType: TextInputType.number,
                inputFormatters: [_ExpiryFormatter()],
                decoration: const InputDecoration(labelText: 'Expiry (MM/YY)'),
                validator: _expiryValidator,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _cvv,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                obscureText: true,
                decoration: const InputDecoration(labelText: 'CVV'),
                validator: (value) {
                  final digits = value ?? '';
                  return digits.length >= 3 && digits.length <= 4
                      ? null
                      : 'Enter a valid CVV';
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 19 ? digits.substring(0, 19) : digits;
    final formatted = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i > 0 && i % 4 == 0) formatted.write(' ');
      formatted.write(limited[i]);
    }
    final text = formatted.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 4 ? digits.substring(0, 4) : digits;
    final text = limited.length > 2
        ? '${limited.substring(0, 2)}/${limited.substring(2)}'
        : limited;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
