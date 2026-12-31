import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../booking/domain/entities/booking_session.dart';
import '../../../flight/domain/entities/flight.dart';
import '../../../weather/domain/entities/weather_forecast.dart';
import '../../../weather/domain/repositories/weather_repository.dart';
import '../../../weather/presentation/widgets/flight_weather_strip.dart';
import '../../../flight/domain/entities/flight_search_criteria.dart';
import '../../../flight/domain/repositories/flight_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;
  late final FlightRepository _flightRepository;
  late final ScrollController _tabScrollController;
  late final ScrollController _trendingScrollController;
  late final ScrollController _promotionalScrollController;
  List<Flight> _suggestedFlights = [];
  bool _loadingSuggestions = true;
  String? _suggestionsError;
  late _LocalWeather _localWeather;
  late final WeatherRepository _weatherRepository;
  final Map<String, FlightWeatherDay?> _flightWeather = {};

  static const _tabs = ['Flights', 'Hotels', 'Cars', 'Cruise'];

  static const _hotelSuggestions = [
    _HotelSuggestion(
      name: 'The Savoy',
      location: 'London, United Kingdom',
      price: 395,
      rating: 4.8,
      imageUrl:
          'https://images.unsplash.com/photo-1566073771259-6a8506099945?auto=format&fit=crop&w=900&q=80',
    ),
    _HotelSuggestion(
      name: 'The Balmoral',
      location: 'Edinburgh, Scotland',
      price: 280,
      rating: 4.6,
      imageUrl:
          'https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?auto=format&fit=crop&w=900&q=80',
    ),
    _HotelSuggestion(
      name: 'The Lowry Hotel',
      location: 'Manchester, England',
      price: 190,
      rating: 4.7,
      imageUrl:
          'https://images.unsplash.com/photo-1564501049412-61c2a3083791?auto=format&fit=crop&w=900&q=80',
    ),
    _HotelSuggestion(
      name: 'The Grand Brighton',
      location: 'Brighton, England',
      price: 165,
      rating: 4.5,
      imageUrl:
          'https://images.unsplash.com/photo-1568084680786-a84f91d1153c?auto=format&fit=crop&w=900&q=80',
    ),
  ];

  static const _carSuggestions = [
    _CarSuggestion(
      name: 'Toyota Prius',
      category: 'Sedan',
      price: 850,
      seats: 5,
      imageUrl:
          'https://images.unsplash.com/photo-1550355291-b6c1a8b3c3a0?auto=format&fit=crop&w=900&q=80',
    ),
    _CarSuggestion(
      name: 'Honda CR-V',
      category: 'SUV',
      price: 1200,
      seats: 5,
      imageUrl:
          'https://images.unsplash.com/photo-1519641471654-76ce0107ad1b?auto=format&fit=crop&w=900&q=80',
    ),
    _CarSuggestion(
      name: 'Toyota Hiace',
      category: 'Van',
      price: 1800,
      seats: 8,
      imageUrl:
          'https://images.unsplash.com/photo-1563720223185-11003d516935?auto=format&fit=crop&w=900&q=80',
    ),
    _CarSuggestion(
      name: 'Suzuki Alto',
      category: 'Hatchback',
      price: 550,
      seats: 4,
      imageUrl:
          'https://images.unsplash.com/photo-1503376780353-7e6692767b70?auto=format&fit=crop&w=900&q=80',
    ),
  ];

  static const _cruiseSuggestions = [
    _CruiseSuggestion(
      name: 'Symphony of the Seas',
      destination: 'Eastern Caribbean & Bahamas',
      duration: '7 nights',
      sailingDate: '12 Apr 2026',
      price: 1250,
      imageUrl:
          'https://images.unsplash.com/photo-1544565919-13132f0b682e?auto=format&fit=crop&w=900&q=80',
    ),
    _CruiseSuggestion(
      name: 'Harmony of the Seas',
      destination: 'Western Mediterranean',
      duration: '10 nights',
      sailingDate: '03 Jun 2026',
      price: 1890,
      imageUrl:
          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=900&q=80',
    ),
    _CruiseSuggestion(
      name: 'Costa Del Mar',
      destination: 'Alaska Inside Passage',
      duration: '14 nights',
      sailingDate: '22 May 2026',
      price: 2100,
      imageUrl:
          'https://images.unsplash.com/photo-1473448912268-2022ce9509d8?auto=format&fit=crop&w=900&q=80',
    ),
    _CruiseSuggestion(
      name: 'Norwegian Escape',
      destination: 'Hawaii Island Hopper',
      duration: '12 nights',
      sailingDate: '08 Jul 2026',
      price: 2450,
      imageUrl:
          'https://images.unsplash.com/photo-1516483638261-f4dbaf036963?auto=format&fit=crop&w=900&q=80',
    ),
  ];

  static const _trendingDestinations = [
    _TrendingDestination(
      name: 'Belfast',
      subtitle: 'Northern Ireland',
      imageUrl:
          'https://images.unsplash.com/photo-1516483638261-f4dbaf036963?auto=format&fit=crop&w=900&q=80',
    ),
    _TrendingDestination(
      name: 'Glasgow',
      subtitle: 'Scotland',
      imageUrl:
          'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=900&q=80',
    ),
    _TrendingDestination(
      name: 'Northumberland',
      subtitle: 'England',
      imageUrl:
          'https://images.unsplash.com/photo-1473448912268-2022ce9509d8?auto=format&fit=crop&w=900&q=80',
    ),
    _TrendingDestination(
      name: 'Edinburgh',
      subtitle: 'Scotland',
      imageUrl:
          'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?auto=format&fit=crop&w=900&q=80',
    ),
    _TrendingDestination(
      name: 'Cornwall',
      subtitle: 'England',
      imageUrl:
          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=900&q=80',
    ),
  ];

  static const _promotionalUpdates = [
    _PromotionalUpdate(
      title: 'Summer Sale',
      subtitle: '20% OFF on all international flights',
      discount: '20% OFF',
      imageUrl:
          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=900&q=80',
      validUntil: 'Valid until Aug 31',
    ),
    _PromotionalUpdate(
      title: 'Early Bird Discount',
      subtitle: 'Save up to £100 on advance bookings',
      discount: 'UPTO £100',
      imageUrl:
          'https://images.unsplash.com/photo-1436491865332-7a61a109cc05?auto=format&fit=crop&w=900&q=80',
      validUntil: 'Valid until Sep 15',
    ),
    _PromotionalUpdate(
      title: 'Family Package',
      subtitle: '15% OFF on group bookings of 4+',
      discount: '15% OFF',
      imageUrl:
          'https://images.unsplash.com/photo-1476514525535-07fb3b4ae5f1?auto=format&fit=crop&w=900&q=80',
      validUntil: 'Valid until Oct 01',
    ),
    _PromotionalUpdate(
      title: 'Weekend Getaway',
      subtitle: 'Special rates from £99 per night',
      discount: 'FROM £99',
      imageUrl:
          'https://images.unsplash.com/photo-1523906834658-6e24ef2386f8?auto=format&fit=crop&w=900&q=80',
      validUntil: 'Valid until Sep 30',
    ),
    _PromotionalUpdate(
      title: 'Last Minute Deal',
      subtitle: 'Up to 30% OFF on flights this week',
      discount: '30% OFF',
      imageUrl:
          'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?auto=format&fit=crop&w=900&q=80',
      validUntil: 'Valid until Aug 25',
    ),
  ];

  static const _defaultLocalWeather = _LocalWeather(
    locationName: 'Detecting your location...',
    updatedAt: 'Just now',
    temperature: 24,
    feelsLike: 25,
    condition: 'Partly cloudy',
    conditionIcon: Icons.cloud_queue,
    high: 27,
    low: 18,
    hourly: [
      _WeatherHour(label: 'Now', temperature: 24, icon: Icons.cloud_queue),
      _WeatherHour(label: '11 AM', temperature: 25, icon: Icons.cloud_queue),
      _WeatherHour(
        label: '12 PM',
        temperature: 26,
        icon: Icons.wb_sunny_outlined,
      ),
      _WeatherHour(
        label: '1 PM',
        temperature: 27,
        icon: Icons.wb_sunny_outlined,
      ),
      _WeatherHour(label: '2 PM', temperature: 27, icon: Icons.wb_sunny),
      _WeatherHour(
        label: '3 PM',
        temperature: 26,
        icon: Icons.wb_sunny_outlined,
      ),
    ],
    daily: [
      _WeatherDay(day: 'Today', icon: Icons.cloud_queue, high: 27, low: 18),
      _WeatherDay(day: 'Tomorrow', icon: Icons.wb_sunny, high: 29, low: 19),
      _WeatherDay(day: 'Fri', icon: Icons.grain, high: 23, low: 17),
      _WeatherDay(day: 'Sat', icon: Icons.wb_cloudy, high: 22, low: 16),
      _WeatherDay(day: 'Sun', icon: Icons.wb_sunny_outlined, high: 26, low: 18),
    ],
  );

  static const _fallbackLocations = [
    'London, United Kingdom',
    'Colombo, Sri Lanka',
    'Dubai, United Arab Emirates',
    'Singapore',
    'New York, United States',
  ];

  @override
  void initState() {
    super.initState();
    _flightRepository = getIt<FlightRepository>();
    _weatherRepository = getIt<WeatherRepository>();
    _tabScrollController = ScrollController();
    _trendingScrollController = ScrollController();
    _promotionalScrollController = ScrollController();
    _localWeather = _defaultLocalWeather;
    _loadSuggestions();
  }

  @override
  void dispose() {
    _trendingScrollController.dispose();
    _tabScrollController.dispose();
    _promotionalScrollController.dispose();
    super.dispose();
  }

  void _handleTrendingPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) {
      return;
    }

    if (!_trendingScrollController.hasClients) {
      return;
    }

    final horizontalDelta =
        event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs()
            ? event.scrollDelta.dx
            : event.scrollDelta.dy;
    if (horizontalDelta == 0) {
      return;
    }

    final position = _trendingScrollController.position;
    final targetOffset = (position.pixels + horizontalDelta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _trendingScrollController.jumpTo(targetOffset.toDouble());
  }

  void _scrollTrendingBy(double delta) {
    if (!_trendingScrollController.hasClients) {
      return;
    }

    final position = _trendingScrollController.position;
    final targetOffset = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _trendingScrollController.animateTo(
      targetOffset.toDouble(),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  void _handlePromotionalPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) {
      return;
    }

    if (!_promotionalScrollController.hasClients) {
      return;
    }

    final horizontalDelta =
        event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs()
            ? event.scrollDelta.dx
            : event.scrollDelta.dy;
    if (horizontalDelta == 0) {
      return;
    }

    final position = _promotionalScrollController.position;
    final targetOffset = (position.pixels + horizontalDelta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _promotionalScrollController.jumpTo(targetOffset.toDouble());
  }

  void _scrollPromotionalBy(double delta) {
    if (!_promotionalScrollController.hasClients) {
      return;
    }

    final position = _promotionalScrollController.position;
    final targetOffset = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _promotionalScrollController.animateTo(
      targetOffset.toDouble(),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  void _handleTabPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) {
      return;
    }

    if (!_tabScrollController.hasClients) {
      return;
    }

    final horizontalDelta =
        event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs()
            ? event.scrollDelta.dx
            : event.scrollDelta.dy;
    if (horizontalDelta == 0) {
      return;
    }

    final position = _tabScrollController.position;
    final targetOffset = (position.pixels + horizontalDelta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _tabScrollController.jumpTo(targetOffset.toDouble());
  }

  void _scrollTabsBy(double delta) {
    if (!_tabScrollController.hasClients) {
      return;
    }

    final position = _tabScrollController.position;
    final targetOffset = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _tabScrollController.animateTo(
      targetOffset.toDouble(),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  Future<void> _detectLocation() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Text(
                'Select your location',
                style: AppTextStyles.h4,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              for (final location in _fallbackLocations)
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(location, style: AppTextStyles.bodyMedium),
                  onTap: () => Navigator.of(sheetContext).pop(location),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _localWeather = _withLocation(_localWeather, picked);
    });
  }

  Future<void> _refreshLocalWeather() async {
    final current = _localWeather;
    setState(() {
      _localWeather = _LocalWeather(
        locationName: current.locationName,
        updatedAt: 'Just now',
        temperature: current.temperature,
        feelsLike: current.feelsLike,
        condition: current.condition,
        conditionIcon: current.conditionIcon,
        high: current.high,
        low: current.low,
        hourly: current.hourly,
        daily: current.daily,
      );
    });
  }

  _LocalWeather _withLocation(_LocalWeather weather, String locationName) {
    return _LocalWeather(
      locationName: locationName,
      updatedAt: weather.updatedAt,
      temperature: weather.temperature,
      feelsLike: weather.feelsLike,
      condition: weather.condition,
      conditionIcon: weather.conditionIcon,
      high: weather.high,
      low: weather.low,
      hourly: weather.hourly,
      daily: weather.daily,
    );
  }

  Future<void> _loadSuggestions() async {
    setState(() {
      _loadingSuggestions = true;
      _suggestionsError = null;
    });
    try {
      final flights = await _flightRepository.getRecommendations();
      if (mounted) {
        setState(() {
          _suggestedFlights =
              flights.where((f) => f.price > 0).take(4).toList();
          _loadingSuggestions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingSuggestions = false;
          _suggestionsError = e.toString();
        });
      }
    }
  }

  String _formatTime(DateTime dt) {
    return DateFormat.Hm().format(dt);
  }

  String _formatWeatherDate(DateTime dt) {
    return DateFormat('EEE, d MMM').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.message_outlined),
            onPressed: () => context.push('/messages'),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/notifications'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 60,
              child: Stack(
                children: [
                  Listener(
                    onPointerSignal: _handleTabPointerSignal,
                    child: ScrollConfiguration(
                      behavior: const MaterialScrollBehavior().copyWith(
                        dragDevices: {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                          PointerDeviceKind.stylus,
                        },
                      ),
                      child: ListView.separated(
                        controller: _tabScrollController,
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: _tabs.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final selected = i == _tabIndex;
                          return GestureDetector(
                            onTap: () {
                              setState(() => _tabIndex = i);
                              _scrollTabToVisible(i);
                            },
                            child: Container(
                              width: 130,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.accent
                                    : AppColors.surfaceVariant,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _tabs[i],
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? AppColors.textOnAccent
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        icon: Icons.chevron_left,
                        onTap: () => _scrollTabsBy(-160),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        icon: Icons.chevron_right,
                        onTap: () => _scrollTabsBy(160),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  void _scrollTabToVisible(int index) {
    if (!_tabScrollController.hasClients) {
      return;
    }

    final controller = _tabScrollController;
    const itemWidth = 130.0;
    const separatorWidth = 8.0;
    final itemStart = index * (itemWidth + separatorWidth);
    final itemEnd = itemStart + itemWidth;

    final viewportWidth = controller.position.viewportDimension;
    final currentPixels = controller.position.pixels;
    final maxPixels = controller.position.maxScrollExtent;

    final fullyVisibleStart = itemStart - currentPixels;
    final fullyVisibleEnd = itemEnd - currentPixels;

    double? target;
    const edgePadding = 16.0;
    if (fullyVisibleStart < edgePadding) {
      target = (itemStart - edgePadding).clamp(0.0, maxPixels);
    } else if (fullyVisibleEnd > viewportWidth - edgePadding) {
      target = (itemEnd - viewportWidth + edgePadding).clamp(0.0, maxPixels);
    }

    if (target != null && (target - currentPixels).abs() > 1) {
      controller.animateTo(
        target.toDouble(),
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    }
  }

  Widget _buildBody() {
    if (_tabIndex == 0) {
      return RefreshIndicator(
        onRefresh: _loadSuggestions,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            const SizedBox(height: 8),
            TextField(
              readOnly: true,
              onTap: () => context.push('/flights/search'),
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context)!.searchFlights,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: const Icon(Icons.tune),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(AppLocalizations.of(context)!.suggestedFlights,
                    style: AppTextStyles.h4),
                TextButton(
                  onPressed: () => context.push('/flights/search'),
                  child: Text(AppLocalizations.of(context)!.seeAll),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildFlightSuggestions(),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(AppLocalizations.of(context)!.trendingDestinations,
                    style: AppTextStyles.h4),
                TextButton(
                  onPressed: () {},
                  child: Text(AppLocalizations.of(context)!.viewAll),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: Stack(
                children: [
                  Listener(
                    onPointerSignal: _handleTrendingPointerSignal,
                    child: ScrollConfiguration(
                      behavior: const MaterialScrollBehavior().copyWith(
                        dragDevices: {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                          PointerDeviceKind.stylus,
                        },
                      ),
                      child: ListView.separated(
                        controller: _trendingScrollController,
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _trendingDestinations.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final destination = _trendingDestinations[index];
                          return SizedBox(
                            width: 180,
                            child: _TrendingDestinationCard(
                              destination: destination,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: 4,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        icon: Icons.chevron_left,
                        onTap: () => _scrollTrendingBy(-200),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        icon: Icons.chevron_right,
                        onTap: () => _scrollTrendingBy(200),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(AppLocalizations.of(context)!.promotionalUpdates,
                    style: AppTextStyles.h4),
                TextButton(
                  onPressed: () {},
                  child: Text(AppLocalizations.of(context)!.viewAll),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: Stack(
                children: [
                  Listener(
                    onPointerSignal: _handlePromotionalPointerSignal,
                    child: ScrollConfiguration(
                      behavior: const MaterialScrollBehavior().copyWith(
                        dragDevices: {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                          PointerDeviceKind.stylus,
                        },
                      ),
                      child: ListView.separated(
                        controller: _promotionalScrollController,
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _promotionalUpdates.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final promotion = _promotionalUpdates[index];
                          return SizedBox(
                            width: 180,
                            child: _PromotionalUpdateCard(
                              promotion: promotion,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    left: 4,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        icon: Icons.chevron_left,
                        onTap: () => _scrollPromotionalBy(-200),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        icon: Icons.chevron_right,
                        onTap: () => _scrollPromotionalBy(200),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(AppLocalizations.of(context)!.weatherAtYourLocation,
                    style: AppTextStyles.h4),
                IconButton(
                  onPressed: _refreshLocalWeather,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh weather',
                ),
              ],
            ),
            const SizedBox(height: 12),
            _LocalWeatherCard(
              weather: _localWeather,
              onDetectLocation: _detectLocation,
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
    }

    if (_tabIndex == 1) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          const SizedBox(height: 8),
          TextField(
            readOnly: true,
            onTap: () => context.push('/flights/search?tab=hotels'),
            decoration: const InputDecoration(
              hintText: 'Search hotels',
              prefixIcon: Icon(Icons.search),
              suffixIcon: Icon(Icons.tune),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(AppLocalizations.of(context)!.suggestedHotels,
                  style: AppTextStyles.h4),
              TextButton(onPressed: () {}, child: const Text('See all')),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _hotelSuggestions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final hotel = _hotelSuggestions[index];
              return _SuggestedHotelCard(
                hotel: hotel,
                onBook: () => context.push('/flights/search?tab=hotels'),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      );
    }

    if (_tabIndex == 2) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          const SizedBox(height: 8),
          TextField(
            readOnly: true,
            onTap: () => context.push('/flights/search?tab=cars'),
            decoration: const InputDecoration(
              hintText: 'Search cars',
              prefixIcon: Icon(Icons.search),
              suffixIcon: Icon(Icons.tune),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(AppLocalizations.of(context)!.suggestedCars,
                  style: AppTextStyles.h4),
              TextButton(
                  onPressed: () {},
                  child: Text(AppLocalizations.of(context)!.seeAll)),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _carSuggestions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final car = _carSuggestions[index];
              return _SuggestedCarCard(
                car: car,
                onBook: () => context.push('/flights/search?tab=cars'),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const SizedBox(height: 8),
        TextField(
          readOnly: true,
          onTap: () => context.push('/flights/search?tab=cruise'),
          decoration: const InputDecoration(
            hintText: 'Search cruises',
            prefixIcon: Icon(Icons.search),
            suffixIcon: Icon(Icons.tune),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(AppLocalizations.of(context)!.suggestedCruises,
                style: AppTextStyles.h4),
            TextButton(
                onPressed: () {},
                child: Text(AppLocalizations.of(context)!.seeAll)),
          ],
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _cruiseSuggestions.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final cruise = _cruiseSuggestions[index];
            return _SuggestedCruiseCard(
              cruise: cruise,
              onBook: () {},
            );
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildFlightSuggestions() {
    if (_loadingSuggestions) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_suggestionsError != null) {
      return Center(
        child: Text(
          'Could not load suggestions. Pull to refresh to retry.',
          style: AppTextStyles.bodySmall,
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_suggestedFlights.isEmpty) {
      return Center(
        child: Text(
          'No flights available at the moment.',
          style: AppTextStyles.bodyMedium,
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _suggestedFlights.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final flight = _suggestedFlights[index];
        final weatherKey =
            '${flight.id}-${flight.departureTime.toIso8601String()}';
        final weather = _flightWeather[weatherKey];

        // Kick off the fetch once per flight; the strip renders as soon as
        // it resolves.
        if (!_flightWeather.containsKey(weatherKey)) {
          _loadFlightWeather(flight, weatherKey);
        }

        return _SuggestedFlightCard(
          flight: flight,
          weather: weather,
          formatDate: _formatWeatherDate,
          formatTime: _formatTime,
          onBook: () => _bookFlight(context, flight),
        );
      },
    );
  }

  void _loadFlightWeather(Flight flight, String key) {
    // Record the pending state so the card does not refetch on rebuild.
    _flightWeather[key] = null;

    _weatherRepository
        .forecastForFlight(
      originCode: flight.origin,
      destinationCode: flight.destination,
      departureTime: flight.departureTime,
      arrivalTime: flight.arrivalTime,
    )
        .then((forecast) {
      if (!mounted) return;
      setState(() => _flightWeather[key] = forecast);
    });
  }

  void _bookFlight(BuildContext context, Flight flight) {
    final session = getIt<BookingSession>()..reset();
    session.searchCriteria = FlightSearchCriteria(
      origin: '${flight.origin} (${flight.origin})',
      destination: '${flight.destination} (${flight.destination})',
      departureDate: flight.departureTime,
      passengers: 1,
    );
    session.selectedOutboundFlight = flight;
    session.outboundFlights = [flight];
    session.currency = flight.currency;
    context.push('/booking/passenger-details');
  }
}

class _SuggestedHotelCard extends StatefulWidget {
  const _SuggestedHotelCard({
    required this.hotel,
    required this.onBook,
  });

  final _HotelSuggestion hotel;
  final VoidCallback onBook;

  @override
  State<_SuggestedHotelCard> createState() => _SuggestedHotelCardState();
}

class _SuggestedHotelCardState extends State<_SuggestedHotelCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final hotel = widget.hotel;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered
                ? AppColors.accent.withValues(alpha: 0.45)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  AppColors.primary.withValues(alpha: _isHovered ? 0.17 : 0.09),
              blurRadius: _isHovered ? 28 : 16,
              offset: Offset(0, _isHovered ? 12 : 7),
            ),
          ],
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              AppColors.surface,
            ],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onBook,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 150,
                      width: double.infinity,
                      child: Image.network(
                        hotel.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: AppColors.surfaceVariant,
                            child: const Icon(Icons.hotel_outlined, size: 40),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          hotel.name,
                          style: AppTextStyles.h4.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star,
                                size: 14, color: AppColors.accent),
                            const SizedBox(width: 4),
                            Text(
                              hotel.rating.toStringAsFixed(1),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          hotel.location,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        '£${hotel.price.toStringAsFixed(0)}',
                        style: AppTextStyles.price.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 110,
                        child: ElevatedButton(
                          onPressed: widget.onBook,
                          style: ElevatedButton.styleFrom(
                            elevation: _isHovered ? 1 : 0,
                          ),
                          child: Text(AppLocalizations.of(context)!.book),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestedFlightCard extends StatefulWidget {
  const _SuggestedFlightCard({
    required this.flight,
    required this.weather,
    required this.formatDate,
    required this.formatTime,
    required this.onBook,
  });

  final Flight flight;
  final FlightWeatherDay? weather;
  final String Function(DateTime) formatDate;
  final String Function(DateTime) formatTime;
  final VoidCallback onBook;

  @override
  State<_SuggestedFlightCard> createState() => _SuggestedFlightCardState();
}

class _SuggestedFlightCardState extends State<_SuggestedFlightCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final flight = widget.flight;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered
                ? AppColors.accent.withValues(alpha: 0.45)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  AppColors.primary.withValues(alpha: _isHovered ? 0.17 : 0.09),
              blurRadius: _isHovered ? 28 : 16,
              offset: Offset(0, _isHovered ? 12 : 7),
            ),
          ],
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              AppColors.surface,
            ],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onBook,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          flight.airline,
                          style: AppTextStyles.h4.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          flight.flightCode,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          flight.source.isNotEmpty ? flight.source : 'Catalog',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          flight.stopsText,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.formatTime(flight.departureTime),
                            style: AppTextStyles.h2.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            flight.origin,
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Column(
                            children: [
                              Text(
                                flight.duration.isNotEmpty
                                    ? flight.duration
                                    : flight.stopsText,
                                style: AppTextStyles.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Container(
                                height: 2,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.accent,
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                flight.stopsText,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            widget.formatTime(flight.arrivalTime),
                            style: AppTextStyles.h2.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            flight.destination,
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (widget.weather != null) ...[
                    const SizedBox(height: 14),
                    FlightWeatherStrip(
                      weather: widget.weather!,
                      formatDate: widget.formatDate,
                      origin: flight.origin,
                      destination: flight.destination,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        '£${flight.price.toStringAsFixed(0)}',
                        style: AppTextStyles.price.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 110,
                        child: ElevatedButton(
                          onPressed: widget.onBook,
                          style: ElevatedButton.styleFrom(
                            elevation: _isHovered ? 1 : 0,
                          ),
                          child: Text(AppLocalizations.of(context)!.book),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestedCruiseCard extends StatefulWidget {
  const _SuggestedCruiseCard({
    required this.cruise,
    required this.onBook,
  });

  final _CruiseSuggestion cruise;
  final VoidCallback onBook;

  @override
  State<_SuggestedCruiseCard> createState() => _SuggestedCruiseCardState();
}

class _SuggestedCruiseCardState extends State<_SuggestedCruiseCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final cruise = widget.cruise;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered
                ? AppColors.accent.withValues(alpha: 0.45)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  AppColors.primary.withValues(alpha: _isHovered ? 0.17 : 0.09),
              blurRadius: _isHovered ? 28 : 16,
              offset: Offset(0, _isHovered ? 12 : 7),
            ),
          ],
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              AppColors.surface,
            ],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onBook,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  child: SizedBox(
                    height: 100,
                    width: double.infinity,
                    child: Image.network(
                      cruise.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: AppColors.surfaceVariant,
                          child: const Icon(Icons.image_not_supported),
                        );
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              cruise.name,
                              style: AppTextStyles.bodyLarge.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              cruise.duration,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              cruise.destination,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            cruise.sailingDate,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            '£${cruise.price.toStringAsFixed(0)}',
                            style: AppTextStyles.price.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: 110,
                            child: ElevatedButton(
                              onPressed: widget.onBook,
                              style: ElevatedButton.styleFrom(
                                elevation: _isHovered ? 1 : 0,
                              ),
                              child: Text(AppLocalizations.of(context)!.book),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestedCarCard extends StatefulWidget {
  const _SuggestedCarCard({
    required this.car,
    required this.onBook,
  });

  final _CarSuggestion car;
  final VoidCallback onBook;

  @override
  State<_SuggestedCarCard> createState() => _SuggestedCarCardState();
}

class _SuggestedCarCardState extends State<_SuggestedCarCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final car = widget.car;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isHovered
                ? AppColors.accent.withValues(alpha: 0.45)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  AppColors.primary.withValues(alpha: _isHovered ? 0.17 : 0.09),
              blurRadius: _isHovered ? 28 : 16,
              offset: const Offset(0, 12),
            ),
          ],
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              AppColors.surface,
            ],
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onBook,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 150,
                      width: double.infinity,
                      child: Image.network(
                        car.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.surfaceVariant,
                          alignment: Alignment.center,
                          child: const Icon(Icons.directions_car,
                              size: 52, color: AppColors.primary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          car.name,
                          style: AppTextStyles.h4.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${car.seats} seats',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          car.category,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Car rental',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        '£${car.price.toStringAsFixed(0)}',
                        style: AppTextStyles.price.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 110,
                        child: ElevatedButton(
                          onPressed: widget.onBook,
                          style: ElevatedButton.styleFrom(
                            elevation: _isHovered ? 1 : 0,
                          ),
                          child: const Text('Book'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HotelSuggestion {
  const _HotelSuggestion({
    required this.name,
    required this.location,
    required this.price,
    required this.rating,
    required this.imageUrl,
  });

  final String name;
  final String location;
  final double price;
  final double rating;
  final String imageUrl;
}

class _CarSuggestion {
  const _CarSuggestion({
    required this.name,
    required this.category,
    required this.price,
    required this.seats,
    required this.imageUrl,
  });

  final String name;
  final String category;
  final double price;
  final int seats;
  final String imageUrl;
}

class _CruiseSuggestion {
  const _CruiseSuggestion({
    required this.name,
    required this.destination,
    required this.duration,
    required this.sailingDate,
    required this.price,
    required this.imageUrl,
  });

  final String name;
  final String destination;
  final String duration;
  final String sailingDate;
  final double price;
  final String imageUrl;
}

class _TrendingDestination {
  const _TrendingDestination({
    required this.name,
    required this.subtitle,
    required this.imageUrl,
  });

  final String name;
  final String subtitle;
  final String imageUrl;
}

class _PromotionalUpdate {
  const _PromotionalUpdate({
    required this.title,
    required this.subtitle,
    required this.discount,
    required this.imageUrl,
    required this.validUntil,
  });

  final String title;
  final String subtitle;
  final String discount;
  final String imageUrl;
  final String validUntil;
}

class _TrendingDestinationCard extends StatefulWidget {
  const _TrendingDestinationCard({required this.destination});

  final _TrendingDestination destination;

  @override
  State<_TrendingDestinationCard> createState() =>
      _TrendingDestinationCardState();
}

class _TrendingDestinationCardState extends State<_TrendingDestinationCard> {
  bool _isHighlighted = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isHighlighted ? 0.97 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {},
          onHighlightChanged: (value) {
            if (_isHighlighted != value) {
              setState(() => _isHighlighted = value);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                widget.destination.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppColors.surfaceVariant,
                    child: const Icon(Icons.image_not_supported),
                  );
                },
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black87,
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.destination.name,
                        style: AppTextStyles.h4.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.destination.subtitle,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromotionalUpdateCard extends StatefulWidget {
  const _PromotionalUpdateCard({required this.promotion});

  final _PromotionalUpdate promotion;

  @override
  State<_PromotionalUpdateCard> createState() => _PromotionalUpdateCardState();
}

class _PromotionalUpdateCardState extends State<_PromotionalUpdateCard> {
  bool _isHighlighted = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isHighlighted ? 0.97 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {},
          onHighlightChanged: (value) {
            if (_isHighlighted != value) {
              setState(() => _isHighlighted = value);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                widget.promotion.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppColors.surfaceVariant,
                    child: const Icon(Icons.image_not_supported),
                  );
                },
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black87,
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.promotion.title,
                        style: AppTextStyles.h4.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.promotion.subtitle,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.promotion.validUntil,
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    widget.promotion.discount,
                    style: AppTextStyles.badge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherHour {
  const _WeatherHour({
    required this.label,
    required this.temperature,
    required this.icon,
  });

  final String label;
  final int temperature;
  final IconData icon;
}

class _WeatherDay {
  const _WeatherDay({
    required this.day,
    required this.icon,
    required this.high,
    required this.low,
  });

  final String day;
  final IconData icon;
  final int high;
  final int low;
}

class _LocalWeather {
  const _LocalWeather({
    required this.locationName,
    required this.updatedAt,
    required this.temperature,
    required this.feelsLike,
    required this.condition,
    required this.conditionIcon,
    required this.high,
    required this.low,
    required this.hourly,
    required this.daily,
  });

  final String locationName;
  final String updatedAt;
  final int temperature;
  final int feelsLike;
  final String condition;
  final IconData conditionIcon;
  final int high;
  final int low;
  final List<_WeatherHour> hourly;
  final List<_WeatherDay> daily;
}

class _LocalWeatherCard extends StatelessWidget {
  const _LocalWeatherCard({
    required this.weather,
    required this.onDetectLocation,
  });

  final _LocalWeather weather;
  final VoidCallback onDetectLocation;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryLight, AppColors.primary],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: Colors.white70,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      weather.locationName,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onDetectLocation,
                    icon: const Icon(Icons.my_location, size: 16),
                    label: Text(AppLocalizations.of(context)!.useMyLocation),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(weather.conditionIcon, color: Colors.white, size: 72),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${weather.temperature}°C',
                          style: AppTextStyles.h1.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          weather.condition,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Feels like ${weather.feelsLike}°  ·  H: ${weather.high}°  L: ${weather.low}°',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: weather.hourly.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final hour = weather.hourly[index];
                  final isNow = index == 0;
                  return Container(
                    width: 68,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color:
                          Colors.white.withValues(alpha: isNow ? 0.22 : 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          hour.label,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        Icon(hour.icon, color: Colors.white, size: 22),
                        Text(
                          '${hour.temperature}°',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Container(
              color: Colors.black.withValues(alpha: 0.18),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 14, color: Colors.white70),
                      const SizedBox(width: 6),
                      Text(
                        '5 day forecast',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final day in weather.daily)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 70,
                            child: Text(
                              day.day,
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: Colors.white),
                            ),
                          ),
                          Icon(day.icon, color: Colors.white70, size: 18),
                          const Spacer(),
                          Text(
                            '${day.high}°',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${day.low}°',
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  const Icon(Icons.schedule, size: 12, color: Colors.white54),
                  const SizedBox(width: 4),
                  Text(
                    'Updated ${weather.updatedAt}',
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarouselArrowButton extends StatelessWidget {
  const _CarouselArrowButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black45,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}
