import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/car_hire_booking.dart';
import '../../domain/entities/car_search_criteria.dart';
import '../../domain/entities/car_vehicle.dart';

class CarConfirmationScreen extends StatefulWidget {
  const CarConfirmationScreen({
    super.key,
    this.booking = const {},
    this.car,
    this.criteria,
    this.total,
    this.extras = const [],
    this.guest = const {},
    this.last4,
  });

  final Map<String, dynamic> booking;
  final CarVehicle? car;
  final CarSearchCriteria? criteria;
  final double? total;
  final List<String> extras;
  final Map<String, String> guest;
  final String? last4;

  @override
  State<CarConfirmationScreen> createState() => _CarConfirmationScreenState();
}

class _CarConfirmationScreenState extends State<CarConfirmationScreen> {
  CarHireBooking? _booking;
  late final String _reference;
  late final String _paymentMethodText;

  @override
  void initState() {
    super.initState();
    if (widget.booking.isNotEmpty) {
      try {
        _booking = CarHireBooking.fromJson(widget.booking);
      } catch (_) {
        _booking = null;
      }
    }
    _reference = (_booking != null &&
            _booking!.reference.isNotEmpty)
        ? _booking!.reference
        : 'CAR-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
    _paymentMethodText = widget.last4 == null
        ? 'Card'
        : 'Card ending in ${widget.last4}';
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    if (booking != null) {
      return _buildRealConfirmation(context, booking);
    }
    // Fallback when no booking payload is available.
    final car = widget.car;
    final criteria = widget.criteria;
    final total = widget.total ?? 0;
    final days = criteria?.rentalDays ?? 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Booking confirmed')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, size: 48, color: AppColors.success),
              const SizedBox(height: 12),
              Text('Your car is reserved!',
                  style: AppTextStyles.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('Reference: $_reference',
                  style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              if (car != null) Text(car.name, style: AppTextStyles.bodyMedium),
              if (total > 0)
                Text('£${total.toStringAsFixed(2)}',
                    style: AppTextStyles.bodyMedium),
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

  Widget _buildRealConfirmation(BuildContext context, CarHireBooking booking) {
    final confirmed = booking.status.toLowerCase() == 'confirmed';
    final amount = booking.currency.toUpperCase() == 'GBP'
        ? '£${booking.total.toStringAsFixed(2)}'
        : '${booking.currency} ${booking.total.toStringAsFixed(2)}';
    final dates = booking.pickupDate != null && booking.returnDate != null
        ? '${DateFormat('d MMM yyyy').format(booking.pickupDate!)} - '
            '${DateFormat('d MMM yyyy').format(booking.returnDate!)}'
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
              backgroundColor:
                  confirmed ? AppColors.success : AppColors.info,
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
              booking.supplierBookingMessage ??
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
            if (booking.vehicleName.isNotEmpty)
              _row('Vehicle', booking.vehicleName),
            if (booking.companyName.isNotEmpty)
              _row('Rental company', booking.companyName),
            _row('Duration',
                '${booking.rentalDays} day${booking.rentalDays == 1 ? '' : 's'}'),
            if (booking.pickupLocation.isNotEmpty)
              _row('Pick-up location', booking.pickupLocation),
            if (booking.dropoffLocation.isNotEmpty)
              _row('Drop-off location', booking.dropoffLocation),
            if (booking.extras.isNotEmpty)
              _row('Extras', booking.extras.join(', ')),
          ]),
          const SizedBox(height: 16),
          _section('Payment', [
            _row('Payment method', _paymentMethodText),
            _row('Total paid', amount),
            _row('Reference', booking.reference),
            _row('Status', booking.status),
            if (booking.confirmationNumber?.isNotEmpty == true)
              _row('Supplier confirmation', booking.confirmationNumber!),
            if (booking.pnrReference?.isNotEmpty == true)
              _row('Supplier reference', booking.pnrReference!),
            _row('Rental dates', dates),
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
