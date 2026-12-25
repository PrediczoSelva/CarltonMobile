class CruiseDestination {
  const CruiseDestination({
    required this.id,
    required this.name,
    required this.image,
    required this.tagline,
    required this.cruisesCount,
  });

  final String id;
  final String name;
  final String image;
  final String tagline;
  final int cruisesCount;

  factory CruiseDestination.fromJson(Map<String, dynamic> json) {
    dynamic value(String camel, String pascal) => json[camel] ?? json[pascal];
    final count = value('cruisesCount', 'CruisesCount');
    return CruiseDestination(
      id: '${value('id', 'Id') ?? ''}',
      name: '${value('name', 'Name') ?? ''}',
      image: '${value('image', 'Image') ?? ''}',
      tagline: '${value('tagline', 'Tagline') ?? ''}',
      cruisesCount: count is num ? count.toInt() : int.tryParse('$count') ?? 0,
    );
  }
}
