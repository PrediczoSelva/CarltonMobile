import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/car_hire_booking.dart';

class CarConfirmationScreen extends StatefulWidget {
  const CarConfirmationScreen({
    super.key,
    required this.booking,
    this.last4,
  });

  final Map<String, dynamic> booking;
  final String? last4;

  @override
  State<CarConfirmationScreen> createState() => _CarConfirmationScreenState();
}

class _CarConfirmationScreenState extends State<CarConfirmationScreen> {
  late final String _reference;
  late final bool _isCrypto;
  late final CarHireBooking _booking;

  @override
  void initState() {
    super.initState();
    final session = getIt<BookingSession>();
    _isCrypto = session.paymentMethod == 'crypto';

    final backendReference = session.bookingReference;
    _reference = (_isCrypto &&
        backendReference != null &&
        backendReference.isNotEmpty)
        ? backendReference
        : 'CAR-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
    _saveBooking();
  }

  void _saveBooking() {
    final car = widget.car;
    final criteria = widget.criteria;
    if (car == null || criteria == null) return;

    getIt<BookingSession>().carBooking = CarBookingRecord(
      reference: _reference,
      car: car,
      criteria: criteria,
      totalPrice: widget.total ?? car.dailyPrice * criteria.rentalDays,
      extras: List.unmodifiable(widget.extras),
      guest: Map.unmodifiable(widget.guest),
      paymentLast4: widget.last4,
      bookingDate: DateTime.now(),
    );
    _booking = CarHireBooking.fromJson(widget.booking);
  }

  String get _paymentMethodText {
    if (_isCrypto) return 'Crypto (CoinGate)';
    return widget.last4 == null ? 'Card' : 'Card ending in ${widget.last4}';
  }

  @override
  Widget build(BuildContext context) {
    if (_booking.reference.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Confirmation unavailable')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text(
                  'The booking service did not return a confirmation reference.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Back to home',
                  onPressed: () => context.go('/home'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final confirmed = _booking.status.toLowerCase() == 'confirmed';
    final amount = _booking.currency.toUpperCase() == 'GBP'
        ? '£${_booking.total.toStringAsFixed(2)}'
        : '${_booking.currency} ${_booking.total.toStringAsFixed(2)}';
    final dates = _booking.pickupDate != null && _booking.returnDate != null
        ? '${DateFormat('d MMM yyyy').format(_booking.pickupDate!)} - '
            '${DateFormat('d MMM yyyy').format(_booking.returnDate!)}'
        : 'Dates unavailable';

    return Scaffold(
      appBar: AppBar(
          title: Text(confirmed ? 'Booking confirmed' : 'Booking received')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
        children: [
          Center(
            child: CircleAvatar(
              radius: 38,
              backgroundColor: confirmed ? AppColors.success : AppColors.info,
              child: Icon(
                confirmed ? Icons.check : Icons.hourglass_top,
                color: Colors.white,
                size: 44,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              confirmed ? 'Your car is reserved!' : 'Payment received',
              style: AppTextStyles.h2,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              _booking.supplierBookingMessage ??
                  (confirmed
                      ? 'Your booking has been saved.'
                      : 'Your reservation is awaiting confirmation from the rental company.'),
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 22),
          _section('Booking details', [
            _row('Reference', _reference),
            if (car != null) _row('Vehicle', car.name),
            if (car != null) _row('Rental company', car.companyName),
            _row('Duration', '$days day${days == 1 ? '' : 's'}'),
            if (criteria != null)
              _row('Pick-up location', criteria.pickupLocation),
            if (widget.extras.isNotEmpty)
              _row('Extras', widget.extras.join(', ')),
          ]),
          const SizedBox(height: 16),
          _section('Payment', [
            _row('Payment method', _paymentMethodText),
            _row('Total paid', '£${(widget.total ?? 0).toStringAsFixed(2)}'),
            _row('Reference', _booking.reference),
            _row('Status', _booking.status),
            _row('Vehicle', _booking.vehicleName),
            if (_booking.companyName.isNotEmpty)
              _row('Rental company', _booking.companyName),
            if (_booking.pickupLocation.isNotEmpty)
              _row('Pick-up location', _booking.pickupLocation),
            if (_booking.dropoffLocation.isNotEmpty)
              _row('Drop-off location', _booking.dropoffLocation),
            _row('Duration', '${_booking.rentalDays} day(s)'),
            _row('Rental dates', dates),
            if (_booking.extras.isNotEmpty)
              _row('Extras', _booking.extras.join(', ')),
            if (_booking.confirmationNumber?.isNotEmpty == true)
              _row('Supplier confirmation', _booking.confirmationNumber!),
            if (_booking.pnrReference?.isNotEmpty == true)
              _row('Supplier reference', _booking.pnrReference!),
          ]),
          const SizedBox(height: 16),
          _section('Payment', [
            _row(
              'Payment method',
              widget.last4 == null ? 'Card' : 'Card ending in ${widget.last4}',
            ),
            _row('Payment status', _booking.paymentStatus),
            _row('Total paid', amount),
          ]),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Back to home',
            onPressed: () => context.go('/home'),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.h4),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodyMedium
                  .copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}