import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../l10n/app_localizations.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/hotel.dart';
import '../../domain/entities/hotel_search_criteria.dart';

class HotelSearchResultArgs {
  const HotelSearchResultArgs({required this.criteria, required this.hotels});

  final HotelSearchCriteria criteria;
  final List<Hotel> hotels;
}

class HotelResultsScreen extends StatefulWidget {
  const HotelResultsScreen({super.key, required this.args});

  final HotelSearchResultArgs args;

  @override
  State<HotelResultsScreen> createState() => _HotelResultsScreenState();
}

class _HotelResultsScreenState extends State<HotelResultsScreen> {
  String _sort = 'recommended';
  bool _freeCancellationOnly = false;
  int? _minimumStars;

  List<Hotel> get _hotels {
    final filtered = widget.args.hotels.where((hotel) {
      if (_freeCancellationOnly && !hotel.refundable) return false;
      if (_minimumStars != null && hotel.starRating < _minimumStars!) {
        return false;
      }
      return true;
    }).toList();
    switch (_sort) {
      case 'price_low':
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case 'price_high':
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case 'rating':
        filtered.sort((a, b) => b.guestRating.compareTo(a.guestRating));
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final criteria = widget.args.criteria;
    final hotels = _hotels;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.hotelResults),
        actions: [
          if (widget.args.hotels.isNotEmpty)
            Center(
                child: Text(l10n.itemsFound(hotels.length),
                    style:
                        AppTextStyles.bodySmall.copyWith(color: Colors.white))),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          _buildSummary(criteria),
          _buildFilters(),
          Expanded(
            child: hotels.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: hotels.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _HotelCard(
                      hotel: hotels[index],
                      nights: criteria.nights,
                      onViewDetails: () => _viewDetails(context, hotels[index]),
                      onReserve: () => _reserve(context, hotels[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(HotelSearchCriteria criteria) {
    final l10n = AppLocalizations.of(context)!;
    final dateFormat = DateFormat('d MMM');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(criteria.destination, style: AppTextStyles.h4),
                Text(
                  '${dateFormat.format(criteria.checkIn)} - ${dateFormat.format(criteria.checkOut)} · ${criteria.nights} nights · ${criteria.guests} guests · ${criteria.rooms} room${criteria.rooms > 1 ? 's' : ''}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.modifySearchTooltip,
            onPressed: () => context.pop(),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          DropdownButton<String>(
            value: _sort,
            underline: const SizedBox.shrink(),
            items: [
              DropdownMenuItem(
                  value: 'recommended', child: Text(l10n.recommended)),
              DropdownMenuItem(
                  value: 'price_low', child: Text(l10n.priceLowHigh)),
              DropdownMenuItem(
                  value: 'price_high', child: Text(l10n.priceHighLow)),
              DropdownMenuItem(value: 'rating', child: Text(l10n.guestRating)),
            ],
            onChanged: (value) =>
                setState(() => _sort = value ?? 'recommended'),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(l10n.freeCancellation),
            selected: _freeCancellationOnly,
            onSelected: (value) =>
                setState(() => _freeCancellationOnly = value),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(l10n.fourPlusStars),
            selected: _minimumStars == 4,
            onSelected: (value) =>
                setState(() => _minimumStars = value ? 4 : null),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.hotel_outlined,
              size: 52, color: AppColors.textSecondary),
          const SizedBox(height: 12),
          Text(l10n.noHotelsFound, style: AppTextStyles.h4),
          const SizedBox(height: 8),
          Text(l10n.tryChangingFilters),
          TextButton.icon(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.search),
            label: Text(l10n.modifySearch),
          ),
        ],
      ),
    );
  }

  void _viewDetails(BuildContext context, Hotel hotel) {
    context.push('/hotels/${hotel.id}', extra: widget.args.criteria);
  }

  void _reserve(BuildContext context, Hotel hotel) {
    final encodedName = Uri.encodeComponent(hotel.name);
    context.push('/hotels/${hotel.id}/rooms?hotelName=$encodedName',
        extra: widget.args.criteria);
  }
}

class _HotelCard extends StatelessWidget {
  const _HotelCard({
    required this.hotel,
    required this.nights,
    this.onViewDetails,
    this.onReserve,
  });

  final Hotel hotel;
  final int nights;
  final VoidCallback? onViewDetails;
  final VoidCallback? onReserve;

  @override
  Widget build(BuildContext context) {
    final perNight = nights > 0 ? hotel.price / nights : hotel.price;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hotel.thumbnail != null && hotel.thumbnail!.isNotEmpty)
            Image.network(
              hotel.thumbnail!,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _imageFallback(),
            )
          else
            _imageFallback(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(hotel.name,
                    style: AppTextStyles.h4,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(hotel.location,
                    style: AppTextStyles.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (hotel.starRating > 0)
                      _HotelInfoChip(
                        icon: Icons.star,
                        label: '${hotel.starRating} stars',
                        color: AppColors.accent,
                      ),
                    if (hotel.guestRating > 0) ...[
                      if (hotel.starRating > 0) const SizedBox(width: 8),
                      _HotelInfoChip(
                        icon: Icons.thumb_up_outlined,
                        label: 'Guest ${hotel.guestRating.toStringAsFixed(1)}',
                        color: AppColors.textSecondary,
                      ),
                    ],
                    const Spacer(),
                    if (hotel.refundable)
                      const Icon(Icons.check_circle_outline,
                          size: 17, color: AppColors.success),
                    if (hotel.refundable) ...[
                      const SizedBox(width: 4),
                      const Text(
                        'Free cancellation',
                        style: TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '£${perNight.toStringAsFixed(2)}',
                              style: AppTextStyles.price,
                            ),
                            Text(
                              'per night · £${hotel.price.toStringAsFixed(2)} total for $nights night${nights == 1 ? '' : 's'}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.receipt_long_outlined,
                          size: 18, color: AppColors.textSecondary),
                    ],
                  ),
                ),
                if (hotel.amenities.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(hotel.amenities.take(3).join(' · '),
                      style: AppTextStyles.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onViewDetails,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                        ),
                        child: const Text('View Details'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onReserve,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textOnPrimary,
                        ),
                        child: const Text('Reserve'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      height: 150,
      width: double.infinity,
      color: AppColors.surfaceVariant,
      alignment: Alignment.center,
      child: const Icon(Icons.hotel, size: 52, color: AppColors.primary),
    );
  }
}

class _HotelInfoChip extends StatelessWidget {
  const _HotelInfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }
}
