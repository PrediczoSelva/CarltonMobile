class CruiseAddon {
  const CruiseAddon({
    required this.id,
    required this.title,
    required this.category,
    required this.pricePerPerson,
    required this.description,
    this.popular = false,
  });

  final String id;
  final String title;
  final String category;
  final double pricePerPerson;
  final String description;
  final bool popular;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'pricePerPerson': pricePerPerson,
        'description': description,
      };
}

const cruiseAddonCatalog = <CruiseAddon>[
  CruiseAddon(
    id: 'addon-drink-premium',
    title: 'Premium Beverage Package',
    category: 'beverage',
    pricePerPerson: 65,
    description:
        'Unlimited premium cocktails, wine by the glass, beer, and specialty coffees.',
    popular: true,
  ),
  CruiseAddon(
    id: 'addon-wifi-surf',
    title: 'High-Speed Wi-Fi',
    category: 'wifi',
    pricePerPerson: 18,
    description:
        'Stay connected with unlimited high-speed internet for one device.',
  ),
  CruiseAddon(
    id: 'addon-dining-3',
    title: '3-Night Specialty Dining',
    category: 'dining',
    pricePerPerson: 110,
    description:
        'Experience three of our exclusive specialty restaurants at a discounted rate.',
  ),
  CruiseAddon(
    id: 'addon-gratuities',
    title: 'Prepaid Gratuities',
    category: 'insurance',
    pricePerPerson: 16,
    description:
        'Cover all your daily crew gratuities in advance for peace of mind.',
    popular: true,
  ),
];
