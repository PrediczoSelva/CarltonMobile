import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../booking/domain/entities/booking_session.dart';
import '../../data/repositories/hotel_repository.dart';

enum _AvailabilityResult {
  checking,
  available,
  unavailable,
  priceChanged,
  roomsUnavailable,
  failed,
  missingDetails,
}

class HotelAvailabilityScreen extends StatefulWidget {
  const HotelAvailabilityScreen({super.key});

  @override
  State<HotelAvailabilityScreen> createState() =>
      _HotelAvailabilityScreenState();
}

class _HotelAvailabilityScreenState extends State<HotelAvailabilityScreen> {
  final _session = getIt<BookingSession>();
  final _repository = getIt<HotelRepository>();
  _AvailabilityResult _result = _AvailabilityResult.checking;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkAvailability();
  }

  String _normalize(String? value) =>
      (value ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  Future<void> _checkAvailability() async {
    final hotelId = _session.hotelId;
    final criteria = _session.hotelSearchCriteria;
    final selectedOffer = _session.selectedHotelOffer;
    if (hotelId == null || criteria == null || selectedOffer == null) {
      if (mounted) {
        setState(() {
          _result = _AvailabilityResult.missingDetails;
          _error =
              'Hotel and room details are missing. Search again to continue.';
        });
      }
      return;
    }

    setState(() {
      _result = _AvailabilityResult.checking;
      _error = null;
    });

    try {
      final offers = await _repository.getHotelOffers(
        hotelId,
        criteria,
        roomQuantity: _session.hotelRoomQuantity,
      );
      final matchingOffer = offers.where((offer) {
        return _normalize(offer.roomName) ==
                _normalize(selectedOffer.roomName) &&
            _normalize(offer.mealPlan) == _normalize(selectedOffer.mealPlan);
      }).firstOrNull;

      if (matchingOffer == null) {
        _setResult(_AvailabilityResult.unavailable);
        return;
      }
      if ((matchingOffer.price * 100).round() !=
          (selectedOffer.price * 100).round()) {
        _setResult(_AvailabilityResult.priceChanged);
        return;
      }
      if (matchingOffer.availableQuantity < _session.hotelRoomQuantity) {
        _setResult(_AvailabilityResult.roomsUnavailable);
        return;
      }

      var confirmedOffer = matchingOffer;
      if (!hotelId.toLowerCase().startsWith('hotelbeds:')) {
        confirmedOffer = await _repository.verifyHotelOffer(
          hotelId,
          matchingOffer,
          criteria,
          _session.hotelRoomQuantity,
        );
        if ((confirmedOffer.price * 100).round() !=
            (selectedOffer.price * 100).round()) {
          _setResult(_AvailabilityResult.priceChanged);
          return;
        }
        if (confirmedOffer.availableQuantity < _session.hotelRoomQuantity) {
          _setResult(_AvailabilityResult.roomsUnavailable);
          return;
        }
      }

      _session.selectedHotelOffer = confirmedOffer;
      _session.totalPrice = confirmedOffer.price * _session.hotelRoomQuantity;
      _session.currency = confirmedOffer.currency;
      _setResult(_AvailabilityResult.available);
    } catch (error) {
      _setResult(
        _AvailabilityResult.failed,
        error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void _setResult(_AvailabilityResult result, [String? error]) {
    if (!mounted) return;
    setState(() {
      _result = result;
      _error = error;
    });
  }

  void _returnToGuestDetails() => context.pop();

  void _searchAgain() => context.go('/flights/search?tab=hotels');

  String _statusMessage() {
    switch (_result) {
      case _AvailabilityResult.available:
        return 'This room and its price are confirmed for your stay.';
      case _AvailabilityResult.unavailable:
        return 'This hotel room is no longer available for your selected dates.';
      case _AvailabilityResult.priceChanged:
        return 'The room price changed since you selected it. Return to search to review current options.';
      case _AvailabilityResult.roomsUnavailable:
        return 'We could not confirm availability for all ${_session.hotelRoomQuantity} room(s).';
      case _AvailabilityResult.failed:
        return _error ?? 'Availability could not be confirmed.';
      case _AvailabilityResult.missingDetails:
        return _error ?? 'Hotel booking details are missing.';
      case _AvailabilityResult.checking:
        return 'Checking the latest room availability and price with the hotel.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final criteria = _session.hotelSearchCriteria;
    final offer = _session.selectedHotelOffer;
    final isChecking = _result == _AvailabilityResult.checking;
    final canContinue = _result == _AvailabilityResult.available;
    final needsSearch = {
      _AvailabilityResult.unavailable,
      _AvailabilityResult.priceChanged,
      _AvailabilityResult.roomsUnavailable,
      _AvailabilityResult.missingDetails,
    }.contains(_result);
    final isError = _result == _AvailabilityResult.failed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Check room availability'),
        leading: IconButton(
          tooltip: 'Back to guest details',
          onPressed: isChecking ? null : _returnToGuestDetails,
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Icon(
                    isChecking
                        ? Icons.travel_explore
                        : canContinue
                            ? Icons.check_circle_outline
                            : Icons.hotel_outlined,
                    size: 48,
                    color: isError || needsSearch
                        ? AppColors.error
                        : AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isChecking
                        ? 'Checking with the hotel'
                        : canContinue
                            ? 'Room available'
                            : needsSearch
                                ? 'Availability not confirmed'
                                : 'Could not check availability',
                    style: AppTextStyles.h3,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _statusMessage(),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (isChecking) ...[
                    const SizedBox(height: 20),
                    const CircularProgressIndicator(),
                  ],
                ],
              ),
            ),
          ),
          if (offer != null && criteria != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_session.hotelName ?? 'Hotel',
                        style: AppTextStyles.h4),
                    const SizedBox(height: 8),
                    _detail('Room', offer.roomName),
                    _detail(
                      'Stay',
                      '${DateFormat('d MMM yyyy').format(criteria.checkIn)} - '
                          '${DateFormat('d MMM yyyy').format(criteria.checkOut)}',
                    ),
                    _detail('Rooms', '${_session.hotelRoomQuantity}'),
                    _detail(
                      'Guests',
                      '${criteria.adults + criteria.children}',
                    ),
                    _detail(
                      'Total',
                      '${_currency(offer.currency)}'
                          '${(_session.totalPrice ?? offer.price).toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Guest details are saved. No payment is taken during this check.',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (canContinue)
            PrimaryButton(
              label: 'Continue to payment',
              onPressed: () => context.push('/hotels/checkout/payment'),
            )
          else if (needsSearch)
            PrimaryButton(
              label: 'Search for another hotel',
              onPressed: _searchAgain,
            )
          else if (isError)
            Column(
              children: [
                PrimaryButton(
                  label: 'Try availability again',
                  onPressed: _checkAvailability,
                ),
                TextButton(
                  onPressed: _searchAgain,
                  child: const Text('Search for another hotel'),
                ),
              ],
            )
          else
            const SizedBox.shrink(),
          if (!isChecking && _result != _AvailabilityResult.missingDetails)
            TextButton(
              onPressed: isChecking ? null : _returnToGuestDetails,
              child: const Text('Back to guest details'),
            ),
        ],
      ),
    );
  }

  String _currency(String currency) =>
      currency.toUpperCase() == 'GBP' ? '£' : '$currency ';

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppTextStyles.bodyMedium
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}
