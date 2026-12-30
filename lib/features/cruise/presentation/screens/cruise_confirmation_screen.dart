import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/cruise_booking_session.dart';

class CruiseConfirmationScreen extends StatelessWidget {
  const CruiseConfirmationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = getIt<CruiseBookingSession>();
    final booking = session.completedBooking;
    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking confirmation')),
        body: const Center(
          child: Text('No completed cruise booking is available.'),
        ),
      );
    }

    final reference = booking['bookingReference']?.toString() ?? 'Pending';
    final selectedDate =
        booking['selectedDate']?.toString() ?? session.sailing?.dateFrom ?? '';
    final paid = booking['finalPaidAmount'] ?? booking['totalPrice'];
    return Scaffold(
      appBar: AppBar(title: const Text('Booking confirmed')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 72),
            const SizedBox(height: 16),
            Text(
              'Your cruise is booked',
              style: AppTextStyles.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Booking reference: $reference',
              style: AppTextStyles.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detail('Cruise', session.cruise?.title ?? ''),
                    _detail('Ship', session.cruise?.shipName ?? ''),
                    _detail('Departure date', selectedDate),
                    _detail('Cabin', session.cabin?.name ?? ''),
                    _detail('Guests', '${session.guests}'),
                    _detail('Payment method', session.paymentMethod ?? ''),
                    _detail(
                      'Paid',
                      paid == null
                          ? '£${session.totalPrice.toStringAsFixed(2)}'
                          : '£${double.tryParse(paid.toString())?.toStringAsFixed(2) ?? paid}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Back to cruises',
              onPressed: () {
                session.clear();
                context.go('/home');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(label, style: AppTextStyles.bodySmall),
            ),
            Expanded(child: Text(value)),
          ],
        ),
      );
}
