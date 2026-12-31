import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/cruise_booking_session.dart';
import '../../domain/entities/cruise.dart';
import '../../domain/entities/cruise_sailing_option.dart';

class CruiseDetailsArgs {
  const CruiseDetailsArgs({
    required this.cruise,
    required this.guests,
    required this.cabinsCount,
  });

  final Cruise cruise;
  final int guests;
  final int cabinsCount;
}

class CruiseDetailsScreen extends StatelessWidget {
  const CruiseDetailsScreen({
    super.key,
    required this.cruise,
    this.guests = 1,
    this.cabinsCount = 1,
  });

  final Cruise cruise;
  final int guests;
  final int cabinsCount;

  @override
  Widget build(BuildContext context) {
    final dateFormat = cruise.departureDates.isNotEmpty
        ? cruise.departureDates.first
        : 'Date to be confirmed';
    final itineraryDayLabel = cruise.itinerary.length == 1 ? 'day' : 'days';

    return Scaffold(
      appBar: AppBar(
        title: Text(cruise.title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (cruise.heroImage.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                cruise.heroImage,
                width: double.infinity,
                height: 220,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 220,
                  color: AppColors.surfaceVariant,
                  child: const Icon(Icons.directions_boat,
                      size: 64, color: AppColors.primary),
                ),
              ),
            )
          else
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.directions_boat,
                  size: 64, color: AppColors.primary),
            ),
          const SizedBox(height: 16),
          Text('${cruise.cruiseLine} · ${cruise.shipName}',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primary, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(cruise.title, style: AppTextStyles.h3),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${cruise.departurePort} → ${cruise.returnPort}',
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text('$dateFormat · ${cruise.durationNights} nights',
                  style: AppTextStyles.bodyMedium),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.star, size: 18, color: AppColors.accent),
              Text(
                  ' ${cruise.shipRating.toStringAsFixed(1)} (${cruise.reviewsCount} reviews)',
                  style: AppTextStyles.bodyMedium),
            ],
          ),
          const SizedBox(height: 16),
          if (cruise.overview.isNotEmpty) ...[
            Text('Overview', style: AppTextStyles.h4),
            const SizedBox(height: 8),
            Text(cruise.overview, style: AppTextStyles.bodyMedium),
            const SizedBox(height: 16),
          ],
          if (cruise.highlights.isNotEmpty) ...[
            Text('Highlights', style: AppTextStyles.h4),
            const SizedBox(height: 8),
            ...cruise.highlights.map((highlight) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle_outlined,
                          size: 18, color: AppColors.success),
                      const SizedBox(width: 8),
                      Expanded(
                          child:
                              Text(highlight, style: AppTextStyles.bodyMedium)),
                    ],
                  ),
                )),
            const SizedBox(height: 16),
          ],
          Text(
            'Detailed Sailing Schedule '
            '(${cruise.itinerary.length} $itineraryDayLabel)',
            style: AppTextStyles.h4,
          ),
          const SizedBox(height: 8),
          if (cruise.itinerary.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'The detailed sailing schedule is currently unavailable.',
                style: AppTextStyles.bodyMedium,
              ),
            )
          else ...[
            ...cruise.itinerary.map(_buildItineraryDay),
            const SizedBox(height: 16),
          ],
          if (cruise.inclusions.isNotEmpty) ...[
            Text('Inclusions', style: AppTextStyles.h4),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cruise.inclusions
                  .map((inclusion) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(inclusion, style: AppTextStyles.bodySmall),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],
          Text('Live cabin pricing', style: AppTextStyles.h4),
          const SizedBox(height: 8),
          Text(
            'Choose a sailing date to see current cabin availability and prices.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Book now',
            onPressed: () {
              getIt<CruiseBookingSession>().begin(
                cruise,
                guests: guests,
                cabinsCount: cabinsCount,
              );
              context.push('/cruises/booking');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildItineraryDay(CruiseItineraryDay day) {
    final place = day.port.isNotEmpty ? day.port : 'At sea';
    final country = day.country.trim();
    final timings = [
      if (day.arrives.trim().isNotEmpty) 'Arrives ${day.arrives}',
      if (day.departs.trim().isNotEmpty) 'Departs ${day.departs}',
    ].join(' · ');
    final coordinates = _coordinates(day.latitude, day.longitude);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.surfaceVariant,
          child: Text(
            '${day.day}',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text('Day ${day.day} · $place'),
        subtitle: Text([
          if (country.isNotEmpty) country,
          if (timings.isNotEmpty) timings,
        ].join(' · ')),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (day.portImageUrl?.isNotEmpty == true) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                day.portImageUrl!,
                width: double.infinity,
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (day.activity.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(day.activity, style: AppTextStyles.bodyMedium),
            ),
            const SizedBox(height: 8),
          ],
          if (day.portSummary?.isNotEmpty == true) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(day.portSummary!, style: AppTextStyles.bodySmall),
            ),
            const SizedBox(height: 8),
          ],
          if (day.highlights.isNotEmpty) ...[
            for (final highlight in day.highlights)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(highlight, style: AppTextStyles.bodySmall),
                    ),
                  ],
                ),
              ),
          ],
          if (day.unlocode?.isNotEmpty == true || coordinates.isNotEmpty) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                [
                  if (day.unlocode?.isNotEmpty == true) day.unlocode!,
                  if (coordinates.isNotEmpty) coordinates,
                ].join(' · '),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _coordinates(String? latitude, String? longitude) {
    final lat = double.tryParse(latitude ?? '');
    final lon = double.tryParse(longitude ?? '');
    if (lat == null || lon == null) return '';
    return '${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)}';
  }
}
