import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../booking/domain/entities/booking_session.dart';

class HotelConfirmationScreen extends StatelessWidget {
  const HotelConfirmationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = getIt<BookingSession>();
    final booking = session.hotelBookingConfirmation;
    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hotel booking')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    size: 48, color: AppColors.error),
                const SizedBox(height: 12),
                Text(
                  'A booking confirmation is not available. Please check My Trips or contact support before trying again.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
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

    final criteria = session.hotelSearchCriteria;
    final totalPaid = booking.price + booking.taxes;
    return Scaffold(
      appBar: AppBar(title: const Text('Hotel booking confirmation')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
        children: [
          const CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.success,
            child: Icon(Icons.check, color: Colors.white, size: 48),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text('Your hotel is booked', style: AppTextStyles.h2),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'The booking below was confirmed by the hotel booking service.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 22),
          _section('Booking details', [
            _row('Reference', booking.bookingReference),
            if (booking.confirmationNumber?.isNotEmpty == true)
              _row('Hotel confirmation', booking.confirmationNumber!),
            if (booking.hotelOrderId?.isNotEmpty == true)
              _row('Hotel order', booking.hotelOrderId!),
            _row('Status', booking.bookingStatus),
            _row('Hotel', booking.hotelName),
            if (booking.roomName?.isNotEmpty == true)
              _row('Room', booking.roomName!),
            _row(
              'Stay',
              '${_formatDate(booking.checkIn)} - ${_formatDate(booking.checkOut)}',
            ),
            _row('Rooms', '${booking.rooms}'),
            _row('Guests', '${booking.adults + booking.children}'),
            if (criteria != null)
              _row('Destination', booking.destination ?? criteria.destination),
            _row(
              'Total paid',
              '${_currencySymbol(booking.currency)}${totalPaid.toStringAsFixed(2)}',
            ),
          ]),
          const SizedBox(height: 16),
          _section('Lead guest', [
            _row(
              'Name',
              '${booking.guest.firstName} ${booking.guest.lastName}'.trim(),
            ),
            _row('Email', booking.guest.email),
            _row('Phone', booking.guest.phone),
            _row('Country', booking.guest.country),
            if (booking.additionalGuests.isNotEmpty)
              _row(
                'Additional guests',
                booking.additionalGuests
                    .map(
                      (guest) => [
                        guest.firstName,
                        guest.lastName,
                        if (guest.age != null) '(${guest.age})',
                      ].join(' '),
                    )
                    .join(', '),
              ),
            if (session.hotelEmergencyContact?.isNotEmpty == true)
              _row('Emergency contact', session.hotelEmergencyContact!),
          ]),
          const SizedBox(height: 16),
          _section('Payment', [
            _row('Method', 'Card'),
            _row('Payment status', booking.paymentStatus),
            if (session.hotelPaymentLast4 != null)
              _row('Card', '•••• ${session.hotelPaymentLast4}'),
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

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    return date == null ? value : DateFormat('d MMM yyyy').format(date);
  }

  String _currencySymbol(String currency) =>
      currency.toUpperCase() == 'GBP' ? '£' : '$currency ';

  Widget _section(String title, List<Widget> children) => Card(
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

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value.isEmpty ? '—' : value,
                textAlign: TextAlign.right,
                style: AppTextStyles.bodyMedium
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}
