import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/cruise_booking_session.dart';
import '../../domain/entities/cruise.dart';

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
                      Expanded(child: Text(highlight, style: AppTextStyles.bodyMedium)),
                    ],
                  ),
                )),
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
                        padding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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

}
