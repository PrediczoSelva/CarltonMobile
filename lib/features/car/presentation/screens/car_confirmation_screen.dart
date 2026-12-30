import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/car_search_criteria.dart';
import '../../domain/entities/car_vehicle.dart';

class CarConfirmationScreen extends StatefulWidget {
  const CarConfirmationScreen({
    super.key,
    this.car,
    this.criteria,
    this.total,
    this.extras = const [],
    this.guest = const {},
    this.last4,
  });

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
  late final String _reference;
  late final bool _isCrypto;

  @override
  void initState() {
    super.initState();
    _reference =
        'CAR-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
    _isCrypto = false;
  }

  String get _paymentMethodText {
    return widget.last4 == null ? 'Card' : 'Card ending in ${widget.last4}';
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final criteria = widget.criteria;
    final days = criteria?.rentalDays ?? 1;
    final total = widget.total ?? 0;

    if (car == null || criteria == null) {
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
                  'The booking details are missing. Please try again.',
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

    final confirmed = true;
    final amount = '£${total.toStringAsFixed(2)}';
    final dates =
        '${_formatDate(criteria.pickupDate)} - ${_formatDate(criteria.returnDate)}';

    return Scaffold(
      appBar: AppBar(title: const Text('Booking confirmed')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
        children: [
          Center(
            child: CircleAvatar(
              radius: 38,
              backgroundColor: AppColors.success,
              child: const Icon(
                Icons.check,
                color: Colors.white,
                size: 44,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Your car is reserved!',
              style: AppTextStyles.h2,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Your booking has been saved.',
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 22),
          _section('Booking details', [
            _row('Reference', _reference),
            _row('Vehicle', car.name),
            _row('Rental company', car.companyName),
            _row('Duration', '$days day${days == 1 ? '' : 's'}'),
            _row('Pick-up location', criteria.pickupLocation),
            if (widget.extras.isNotEmpty)
              _row('Extras', widget.extras.join(', ')),
          ]),
          const SizedBox(height: 16),
          _section('Payment', [
            _row('Payment method', _paymentMethodText),
            _row('Total paid', amount),
            _row('Reference', _reference),
            _row('Status', 'Confirmed'),
            _row('Vehicle', car.name),
            if (car.companyName.isNotEmpty)
              _row('Rental company', car.companyName),
            _row('Pick-up location', criteria.pickupLocation),
            if (criteria.dropoffLocation.isNotEmpty)
              _row('Drop-off location', criteria.dropoffLocation),
            _row('Duration', '${criteria.rentalDays} day(s)'),
            _row('Rental dates', dates),
            if (widget.extras.isNotEmpty)
              _row('Extras', widget.extras.join(', ')),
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

  String _formatDate(DateTime? date) {
    if (date == null) return 'Dates unavailable';
    return DateFormat('dd MM yyyy').format(date);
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
