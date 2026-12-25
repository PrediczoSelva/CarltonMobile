import 'cruise_sailing_option.dart';

class Cruise {
  const Cruise({
    required this.id,
    required this.title,
    required this.cruiseLine,
    required this.shipName,
    required this.shipRating,
    required this.reviewsCount,
    required this.destination,
    required this.departurePort,
    required this.returnPort,
    required this.durationNights,
    required this.departureDates,
    required this.heroImage,
    required this.overview,
    required this.highlights,
    required this.inclusions,
    required this.tags,
    required this.startingPrice,
    this.cruiseLineLogo,
    this.galleryImages = const [],
    this.itinerary = const [],
    this.cabins = const [],
    this.diningOptions = const [],
    this.amenities = const [],
    this.discountPercentage,
    this.featured = false,
    this.sailings = const {},
  });

  final String id;
  final String title;
  final String cruiseLine;
  final String? cruiseLineLogo;
  final String shipName;
  final double shipRating;
  final int reviewsCount;
  final String destination;
  final String departurePort;
  final String returnPort;
  final int durationNights;
  final List<String> departureDates;
  final String heroImage;
  final List<String> galleryImages;
  final String overview;
  final List<String> highlights;
  final List<String> inclusions;
  final List<String> tags;
  final List<CruiseItineraryDay> itinerary;
  final List<CruiseCabin> cabins;
  final List<Map<String, dynamic>> diningOptions;
  final List<Map<String, dynamic>> amenities;
  final double startingPrice;
  final int? discountPercentage;
  final bool featured;
  final Map<String, CruiseSailingOption> sailings;

  factory Cruise.fromJson(Map<String, dynamic> json) {
    dynamic value(String camel, String pascal) => json[camel] ?? json[pascal];
    double number(dynamic raw) =>
        raw is num ? raw.toDouble() : double.tryParse('$raw') ?? 0;
    int integer(dynamic raw) =>
        raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
    List<String> strings(dynamic raw) => raw is List
        ? raw.map((item) => '$item').toList(growable: false)
        : const [];
    List<T> objects<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((item) => fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    }
    List<Map<String, dynamic>> maps(dynamic raw) => raw is List
        ? raw
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(growable: false)
        : const [];
    Map<String, CruiseSailingOption> sailingOptions(dynamic raw) {
      if (raw is! Map) return const {};
      return raw.entries.where((entry) => entry.value is Map).fold(
        <String, CruiseSailingOption>{},
        (result, entry) {
          result['${entry.key}'] = CruiseSailingOption.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
          return result;
        },
      );
    }

    final dates = value('departureDates', 'DepartureDates');
    return Cruise(
      id: '${value('id', 'Id') ?? ''}',
      title: '${value('title', 'Title') ?? 'Cruise'}',
      cruiseLine: '${value('cruiseLine', 'CruiseLine') ?? ''}',
      cruiseLineLogo: value('cruiseLineLogo', 'CruiseLineLogo')?.toString(),
      shipName: '${value('shipName', 'ShipName') ?? ''}',
      shipRating: number(value('shipRating', 'ShipRating')),
      reviewsCount: integer(value('reviewsCount', 'ReviewsCount')),
      destination: '${value('destination', 'Destination') ?? ''}',
      departurePort: '${value('departurePort', 'DeparturePort') ?? ''}',
      returnPort: '${value('returnPort', 'ReturnPort') ?? ''}',
      durationNights: integer(value('durationNights', 'DurationNights')),
      departureDates: strings(dates),
      heroImage: '${value('heroImage', 'HeroImage') ?? ''}',
      galleryImages: strings(value('galleryImages', 'GalleryImages')),
      overview: '${value('overview', 'Overview') ?? ''}',
      highlights: strings(value('highlights', 'Highlights')),
      inclusions: strings(value('inclusions', 'Inclusions')),
      tags: strings(value('tags', 'Tags')),
      startingPrice: number(value('startingPrice', 'StartingPrice')),
      itinerary: objects(
        value('itinerary', 'Itinerary'),
        CruiseItineraryDay.fromJson,
      ),
      cabins: objects(value('cabins', 'Cabins'), CruiseCabin.fromJson),
      diningOptions: maps(value('diningOptions', 'DiningOptions')),
      amenities: maps(value('amenities', 'Amenities')),
      discountPercentage: value('discountPercentage', 'DiscountPercentage')
          is num
          ? (value('discountPercentage', 'DiscountPercentage') as num).toInt()
          : null,
      featured: value('featured', 'Featured') == true,
      sailings: sailingOptions(value('sailings', 'Sailings')),
    );
  }
}
