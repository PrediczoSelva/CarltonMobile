class CruiseCabin {
  const CruiseCabin({
    required this.id,
    required this.type,
    required this.name,
    required this.categoryCode,
    required this.description,
    required this.sizeSqFt,
    required this.maxOccupancy,
    required this.bedConfig,
    required this.deckNumbers,
    required this.pricePerPerson,
    required this.availableCount,
    required this.amenities,
    required this.imageUrl,
    this.availability,
    this.isTransportInclusive = false,
  });

  final String id;
  final String type;
  final String name;
  final String categoryCode;
  final String description;
  final int sizeSqFt;
  final int maxOccupancy;
  final String bedConfig;
  final String deckNumbers;
  final double pricePerPerson;
  final int availableCount;
  final List<String> amenities;
  final String imageUrl;
  final String? availability;
  final bool isTransportInclusive;

  factory CruiseCabin.fromJson(Map<String, dynamic> json) {
    dynamic value(String camel, String pascal) => json[camel] ?? json[pascal];
    double number(dynamic raw) =>
        raw is num ? raw.toDouble() : double.tryParse('$raw') ?? 0;
    int integer(dynamic raw) =>
        raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
    List<String> strings(dynamic raw) => raw is List
        ? raw.map((item) => '$item').toList(growable: false)
        : const [];

    return CruiseCabin(
      id: '${value('id', 'Id') ?? ''}',
      type: '${value('type', 'Type') ?? ''}',
      name: '${value('name', 'Name') ?? ''}',
      categoryCode: '${value('categoryCode', 'CategoryCode') ?? ''}',
      description: '${value('description', 'Description') ?? ''}',
      sizeSqFt: integer(value('sizeSqFt', 'SizeSqFt')),
      maxOccupancy: integer(value('maxOccupancy', 'MaxOccupancy')),
      bedConfig: '${value('bedConfig', 'BedConfig') ?? ''}',
      deckNumbers: '${value('deckNumbers', 'DeckNumbers') ?? ''}',
      pricePerPerson: number(value('pricePerPerson', 'PricePerPerson')),
      availableCount: integer(value('availableCount', 'AvailableCount')),
      amenities: strings(value('amenities', 'Amenities')),
      imageUrl: '${value('imageUrl', 'ImageUrl') ?? ''}',
      availability: value('availability', 'Availability')?.toString(),
      isTransportInclusive:
          value('isTransportInclusive', 'IsTransportInclusive') == true,
    );
  }
}

class CruiseItineraryDay {
  const CruiseItineraryDay({
    required this.day,
    required this.port,
    required this.country,
    required this.arrives,
    required this.departs,
    required this.activity,
    required this.highlights,
    this.unlocode,
    this.latitude,
    this.longitude,
    this.portSummary,
    this.portImageUrl,
  });

  final int day;
  final String port;
  final String country;
  final String arrives;
  final String departs;
  final String activity;
  final List<String> highlights;
  final String? unlocode;
  final String? latitude;
  final String? longitude;
  final String? portSummary;
  final String? portImageUrl;

  factory CruiseItineraryDay.fromJson(Map<String, dynamic> json) {
    dynamic value(String camel, String pascal) => json[camel] ?? json[pascal];
    final rawHighlights = value('highlights', 'Highlights');
    return CruiseItineraryDay(
      day: (value('day', 'Day') as num?)?.toInt() ?? 0,
      port: '${value('port', 'Port') ?? ''}',
      country: '${value('country', 'Country') ?? ''}',
      arrives: '${value('arrives', 'Arrives') ?? ''}',
      departs: '${value('departs', 'Departs') ?? ''}',
      activity: '${value('activity', 'Activity') ?? ''}',
      highlights: rawHighlights is List
          ? rawHighlights.map((item) => '$item').toList(growable: false)
          : const [],
      unlocode: value('unlocode', 'Unlocode')?.toString(),
      latitude: value('latitude', 'Latitude')?.toString(),
      longitude: value('longitude', 'Longitude')?.toString(),
      portSummary: value('portSummary', 'PortSummary')?.toString(),
      portImageUrl: value('portImageUrl', 'PortImageUrl')?.toString(),
    );
  }
}

class CruiseSailingOption {
  const CruiseSailingOption({
    required this.dateRef,
    required this.holidayRef,
    required this.dateFrom,
    required this.dateTo,
    required this.availabilityString,
    required this.availabilityNumber,
    required this.startingPrice,
    required this.cabins,
    required this.itinerary,
  });

  final String dateRef;
  final String holidayRef;
  final String dateFrom;
  final String? dateTo;
  final String? availabilityString;
  final int? availabilityNumber;
  final double startingPrice;
  final List<CruiseCabin> cabins;
  final List<CruiseItineraryDay> itinerary;

  factory CruiseSailingOption.fromJson(Map<String, dynamic> json) {
    dynamic value(String camel, String pascal) => json[camel] ?? json[pascal];
    double number(dynamic raw) =>
        raw is num ? raw.toDouble() : double.tryParse('$raw') ?? 0;
    int? optionalInteger(dynamic raw) =>
        raw is num ? raw.toInt() : int.tryParse('$raw');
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

    return CruiseSailingOption(
      dateRef: '${value('dateRef', 'DateRef') ?? ''}',
      holidayRef: '${value('holidayRef', 'HolidayRef') ?? ''}',
      dateFrom: '${value('dateFrom', 'DateFrom') ?? ''}',
      dateTo: value('dateTo', 'DateTo')?.toString(),
      availabilityString:
          value('availabilityString', 'AvailabilityString')?.toString(),
      availabilityNumber:
          optionalInteger(value('availabilityNumber', 'AvailabilityNumber')),
      startingPrice: number(value('startingPrice', 'StartingPrice')),
      cabins: objects(
        value('cabins', 'Cabins'),
        CruiseCabin.fromJson,
      ),
      itinerary: objects(
        value('itinerary', 'Itinerary'),
        CruiseItineraryDay.fromJson,
      ),
    );
  }
}
