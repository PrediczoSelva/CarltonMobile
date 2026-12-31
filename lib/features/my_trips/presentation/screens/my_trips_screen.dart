import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../booking/data/services/local_booking_service.dart';
import '../../../booking/domain/entities/booking.dart';
import '../../../booking/domain/repositories/booking_repository.dart';
import '../../../booking/presentation/bloc/booking_bloc.dart';
import '../../../booking/presentation/bloc/booking_event.dart';
import '../../../booking/presentation/bloc/booking_state.dart';
import '../../../booking/presentation/screens/flight_schedule_change_screen.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../flight/domain/entities/flight.dart';
import '../../../flight/domain/entities/flight_search_criteria.dart';
import '../../../booking/domain/entities/booking_session.dart';
import '../../../booking/domain/entities/passenger.dart';
import '../../../car/data/repositories/car_repository.dart';
import '../../../car/domain/entities/car_hire_booking.dart';
import '../../../cruise/data/repositories/cruise_booking_repository.dart';
import '../../../cruise/domain/entities/cruise_booking_summary.dart';
import '../../../hotel/data/repositories/hotel_repository.dart';
import '../../../hotel/domain/entities/hotel_booking_confirmation.dart';
import '../../../../l10n/app_localizations.dart';

class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen>
    with TickerProviderStateMixin {
  final Set<int> _downloadingIds = {};
  final Set<int> _cancellingIds = {};
  final Map<int, bool> _scheduleChanges = {};
  int? _selectedBookingId;
  int? _hoveredBookingId;
  late TabController _serviceTabController;
  int _lastServiceTabIndex = 0;
  List<Booking> _localBookings = [];
  List<CarHireBooking> _carBookings = [];
  List<CruiseBookingSummary> _cruiseBookings = [];
  List<HotelBookingConfirmation> _hotelBookings = [];
  bool _carBookingsLoading = false;
  String? _carBookingsError;
  bool _hotelBookingsLoading = false;
  String? _hotelBookingsError;
  bool _cruiseBookingsLoading = false;
  String? _cruiseBookingsError;

  @override
  void initState() {
    super.initState();
    _serviceTabController = TabController(length: 4, vsync: this);
    _serviceTabController.addListener(_handleServiceTabChanged);
    if (context.read<AuthBloc>().state is AuthAuthenticated) {
      _loadLocalBookings();
      _loadCarBookings();
      _loadCruiseBookings();
      _loadHotelBookings();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.read<AuthBloc>().state is AuthAuthenticated) {
          context.read<BookingBloc>().add(GetUserBookingsRequested());
        }
      });
    }
  }

  Future<void> _loadLocalBookings() async {
    try {
      final local = LocalBookingService.getAllBookings();
      setState(() {
        _localBookings =
            local.map((json) => _bookingFromLocalJson(json)).toList();
      });
    } catch (_) {}
  }

  Future<void> _loadCruiseBookings() async {
    if (mounted) {
      setState(() {
        _cruiseBookingsLoading = true;
        _cruiseBookingsError = null;
      });
    }
    try {
      final bookings = await getIt<CruiseBookingRepository>().getMyBookings();
      if (!mounted) return;
      setState(() {
        _cruiseBookings = bookings;
        _cruiseBookingsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cruiseBookingsLoading = false;
        _cruiseBookingsError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadHotelBookings() async {
    if (mounted) {
      setState(() {
        _hotelBookingsLoading = true;
        _hotelBookingsError = null;
      });
    }

    try {
      final bookings = await getIt<HotelRepository>().getMyBookings();
      if (!mounted) return;
      setState(() {
        _hotelBookings = bookings;
        _hotelBookingsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _hotelBookingsLoading = false;
        _hotelBookingsError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadCarBookings() async {
    if (_carBookingsLoading) return;
    if (mounted) {
      setState(() {
        _carBookingsLoading = true;
        _carBookingsError = null;
      });
    }
    try {
      final bookings = await getIt<CarRepository>().getMyBookings();
      if (!mounted) return;
      setState(() {
        _carBookings = bookings;
        _carBookingsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _carBookingsLoading = false;
        _carBookingsError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Booking _bookingFromLocalJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as int? ?? 0,
      pnr: json['pnr'] as String? ?? '',
      flight: Flight(
        id: json['id'] as int? ?? 0,
        airline: json['airline'] as String? ?? '',
        flightCode: json['flightCode'] as String? ?? '',
        origin: json['origin'] as String? ?? '',
        destination: json['destination'] as String? ?? '',
        departureTime:
            DateTime.tryParse(json['departureTime'] as String? ?? '') ??
                DateTime.now(),
        arrivalTime: DateTime.tryParse(json['arrivalTime'] as String? ?? '') ??
            DateTime.now(),
        duration: '',
        stops: 0,
        stopLocations: const [],
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
        currency: json['currency'] as String? ?? 'GBP',
        aircraft: '',
        source: json['source'] as String? ?? '',
      ),
      passengers: (json['passengers'] as List<dynamic>?)
              ?.map((p) => Passenger(
                    firstName: p['firstName'] as String? ?? '',
                    lastName: p['lastName'] as String? ?? '',
                    passengerType: p['passengerType'] as int?,
                    dateOfBirth:
                        DateTime.tryParse(p['dateOfBirth'] as String? ?? ''),
                    passportNumber: p['passportNumber'] as String?,
                    country: p['nationality'] as String?,
                  ))
              .toList() ??
          [],
      contactEmail: json['contactEmail'] as String? ?? '',
      contactPhone: json['contactPhone'] as String? ?? '',
      totalPrice: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'GBP',
      status: json['status'] as String? ?? 'Confirmed',
      bookingDate: DateTime.tryParse(json['bookingDate'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  void dispose() {
    _serviceTabController.removeListener(_handleServiceTabChanged);
    _serviceTabController.dispose();
    super.dispose();
  }

  void _handleServiceTabChanged() {
    final index = _serviceTabController.index;
    if (index == _lastServiceTabIndex) return;
    _lastServiceTabIndex = index;
    if (index == 2 && context.read<AuthBloc>().state is AuthAuthenticated) {
      _loadCarBookings();
    }
  }

  Future<void> _checkScheduleChange(
      BuildContext context, Booking booking) async {
    try {
      final repo = getIt<BookingRepository>();
      final change = await repo.getScheduleChangeForBooking(booking.id);
      if (mounted) {
        setState(() {
          _scheduleChanges[booking.id] = change != null && !change.accepted;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          if (authState is! AuthAuthenticated) {
            return _buildGuestPrompt();
          }
          return BlocBuilder<BookingBloc, BookingState>(
            builder: (context, state) {
              List<Booking> allBookings = [];

              if (state is BookingsListLoaded) {
                allBookings.addAll(state.bookings);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  for (final booking in state.bookings) {
                    _checkScheduleChange(context, booking);
                  }
                });
              }

              // Add local bookings
              allBookings.addAll(_localBookings);

              // Remove duplicates by PNR
              final seen = <String>{};
              allBookings = allBookings.where((b) {
                final key = b.pnr.isNotEmpty ? b.pnr : 'id_${b.id}';
                if (seen.contains(key)) return false;
                seen.add(key);
                return true;
              }).toList();

              if (allBookings.isEmpty &&
                  state is! BookingLoading &&
                  !_cruiseBookingsLoading &&
                  _cruiseBookings.isEmpty &&
                  _cruiseBookingsError == null &&
                  !_hotelBookingsLoading &&
                  _hotelBookings.isEmpty &&
                  _hotelBookingsError == null) {
                return _buildEmpty();
              }

              if (state is BookingCancelled) {
                context.read<BookingBloc>().add(GetUserBookingsRequested());
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }

              if (state is BookingError &&
                  allBookings.isEmpty &&
                  !_cruiseBookingsLoading &&
                  _cruiseBookings.isEmpty &&
                  _cruiseBookingsError == null &&
                  !_hotelBookingsLoading &&
                  _hotelBookings.isEmpty &&
                  _hotelBookingsError == null) {
                return _buildError(state.message);
              }

              return _buildTabbedView(allBookings);
            },
          );
        },
      ),
    );
  }

  Widget _buildGuestPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.airplane_ticket_outlined,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.signInToAccessBookings,
              style: AppTextStyles.h4,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              AppLocalizations.of(context)!.guestBookingsMessage,
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.push(AppRoutes.login),
                child: Text(AppLocalizations.of(context)!.signIn),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.push(AppRoutes.signup),
                child: Text(AppLocalizations.of(context)!.createAccount),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.airplane_ticket,
            size: 64,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            'No upcoming trips',
            style: AppTextStyles.h4,
          ),
          const SizedBox(height: 8),
          Text(
            'Your bookings will appear here once you make them',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () {
                context.read<BookingBloc>().add(GetUserBookingsRequested());
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabbedView(List<Booking> allBookings) {
    final now = DateTime.now();

    // --- MOCK DATA: Simulate a schedule change for preview ---
    // Remove this block when the real API is available.
    final mockScheduleChangeBookingIds = <int>{};
    for (final b in allBookings) {
      if (!b.status.toLowerCase().contains('cancel') &&
          !b.flight.departureTime.isBefore(now)) {
        mockScheduleChangeBookingIds.add(b.id);
        break;
      }
    }
    _scheduleChanges.addAll({
      for (final id in mockScheduleChangeBookingIds) id: true,
    });
    // --- END MOCK DATA ---

    final upcoming = allBookings.where((b) {
      final isCancelled = b.status.toLowerCase().contains('cancel');
      final isPast = b.flight.departureTime.isBefore(now);
      return !isCancelled && !isPast;
    }).toList();
    final finished = allBookings.where((b) {
      final isCancelled = b.status.toLowerCase().contains('cancel');
      final isPast = b.flight.departureTime.isBefore(now);
      return !isCancelled && isPast;
    }).toList();
    final cancelled = allBookings.where((b) {
      return b.status.toLowerCase().contains('cancel');
    }).toList();

    return Column(
      children: [
        Container(
          color: AppColors.primary,
          child: TabBar(
            controller: _serviceTabController,
            isScrollable: true,
            labelColor: AppColors.textOnPrimary,
            unselectedLabelColor: const Color(0xFFDCE8F5),
            indicatorColor: AppColors.accent,
            tabs: const [
              Tab(icon: Icon(Icons.flight_outlined), text: 'Flights'),
              Tab(icon: Icon(Icons.hotel_outlined), text: 'Hotels'),
              Tab(icon: Icon(Icons.directions_car_outlined), text: 'Cars'),
              Tab(icon: Icon(Icons.directions_boat_outlined), text: 'Cruise'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _serviceTabController,
            children: [
              _buildFlightBookings(
                allBookings,
                upcoming,
                cancelled,
                finished,
              ),
              _buildServiceBookings(
                icon: Icons.hotel_outlined,
                label: 'hotel',
              ),
              _buildCarBookings(
                icon: Icons.directions_car_outlined,
                label: 'car',
              ),
              _buildCruiseBookings(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFlightBookings(
    List<Booking> allBookings,
    List<Booking> upcoming,
    List<Booking> cancelled,
    List<Booking> finished,
  ) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          _buildPortfolioHeader(allBookings),
          const SizedBox(height: 4),
          _buildStatusTabs(),
          const SizedBox(height: 10),
          Expanded(
            child: TabBarView(
              children: [
                _buildBookingList(upcoming, showCancel: true),
                _buildBookingList(cancelled, showCancel: false),
                _buildBookingList(finished, showCancel: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceBookings({
    required IconData icon,
    required String label,
  }) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text('Your hotel bookings',
                      style: AppTextStyles.bodyLarge),
                ),
                IconButton(
                  tooltip: 'Refresh hotel bookings',
                  onPressed: _hotelBookingsLoading ? null : _loadHotelBookings,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildStatusTabs(),
          const SizedBox(height: 10),
          Expanded(
            child: TabBarView(
              children: [
                _buildHotelBookingStatus(
                    _hotelsByStatus('upcoming'), 'upcoming',
                    icon: icon, label: label),
                _buildHotelBookingStatus(
                    _hotelsByStatus('cancelled'), 'cancelled',
                    icon: icon, label: label),
                _buildHotelBookingStatus(
                    _hotelsByStatus('finished'), 'finished',
                    icon: icon, label: label),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<HotelBookingConfirmation> _hotelsByStatus(String status) {
    final today = DateUtils.dateOnly(DateTime.now());
    return _hotelBookings.where((booking) {
      final bookingStatus = booking.bookingStatus.toLowerCase();
      if (bookingStatus.contains('cancel')) return status == 'cancelled';
      final checkOut = DateTime.tryParse(booking.checkOut);
      final isFinished =
          checkOut != null && DateUtils.dateOnly(checkOut).isBefore(today);
      return status == (isFinished ? 'finished' : 'upcoming');
    }).toList(growable: false);
  }

  Widget _buildHotelBookingStatus(
    List<HotelBookingConfirmation> bookings,
    String status, {
    required IconData icon,
    required String label,
  }) {
    if (_hotelBookingsLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_hotelBookingsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _hotelBookingsError!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _loadHotelBookings,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (bookings.isEmpty) {
      return _buildServiceEmptyState(icon: icon, label: label, status: status);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) => _buildHotelBookingCard(bookings[index]),
    );
  }

  Widget _buildHotelBookingCard(HotelBookingConfirmation booking) {
    final amount = booking.currency.toUpperCase() == 'GBP'
        ? '£${booking.price.toStringAsFixed(2)}'
        : '${booking.currency} ${booking.price.toStringAsFixed(2)}';
    final checkIn = DateTime.tryParse(booking.checkIn);
    final checkOut = DateTime.tryParse(booking.checkOut);
    final stay = checkIn != null && checkOut != null
        ? '${DateFormat('d MMM yyyy').format(checkIn)} - '
            '${DateFormat('d MMM yyyy').format(checkOut)}'
        : '${booking.checkIn} - ${booking.checkOut}';
    final guestName =
        '${booking.guest.firstName} ${booking.guest.lastName}'.trim();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.hotel_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(booking.hotelName, style: AppTextStyles.h4)),
                _buildStatusChip(booking.bookingStatus),
              ],
            ),
            const SizedBox(height: 10),
            if (booking.destination?.isNotEmpty == true)
              _carBookingRow(
                Icons.location_on_outlined,
                'Destination',
                booking.destination!,
              ),
            _carBookingRow(Icons.calendar_today_outlined, 'Stay', stay),
            if (booking.roomName?.isNotEmpty == true)
              _carBookingRow(
                Icons.meeting_room_outlined,
                'Room',
                booking.roomName!,
              ),
            _carBookingRow(
              Icons.people_outline,
              'Guests / rooms',
              '${booking.adults + booking.children} guests / ${booking.rooms} room(s)',
            ),
            if (guestName.isNotEmpty)
              _carBookingRow(Icons.person_outline, 'Lead guest', guestName),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ref: ${booking.bookingReference}',
                    style: AppTextStyles.caption,
                  ),
                ),
                Text(amount, style: AppTextStyles.price),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCruiseBookings() {
    final today = DateUtils.dateOnly(DateTime.now());
    final upcoming = _cruiseBookings.where((booking) {
      return !booking.status.toLowerCase().contains('cancel') &&
          !DateUtils.dateOnly(booking.selectedDate).isBefore(today);
    }).toList();
    final finished = _cruiseBookings.where((booking) {
      return !booking.status.toLowerCase().contains('cancel') &&
          DateUtils.dateOnly(booking.selectedDate).isBefore(today);
    }).toList();
    final cancelled = _cruiseBookings
        .where((booking) => booking.status.toLowerCase().contains('cancel'))
        .toList();

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text('Your cruise bookings',
                      style: AppTextStyles.bodyLarge),
                ),
                IconButton(
                  tooltip: 'Refresh cruise bookings',
                  onPressed:
                      _cruiseBookingsLoading ? null : _loadCruiseBookings,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          _buildStatusTabs(),
          const SizedBox(height: 10),
          Expanded(
            child: TabBarView(
              children: [
                _buildCruiseBookingStatus(upcoming, 'upcoming'),
                _buildCruiseBookingStatus(cancelled, 'cancelled'),
                _buildCruiseBookingStatus(finished, 'finished'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCruiseBookingStatus(
    List<CruiseBookingSummary> bookings,
    String status,
  ) {
    if (_cruiseBookingsLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_cruiseBookingsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _cruiseBookingsError!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _loadCruiseBookings,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (bookings.isEmpty) {
      return _buildServiceEmptyState(
        icon: Icons.directions_boat_outlined,
        label: 'cruise',
        status: status,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) => _buildCruiseBookingCard(bookings[index]),
    );
  }

  Widget _buildCruiseBookingCard(CruiseBookingSummary booking) {
    final amount = booking.currency.toUpperCase() == 'GBP'
        ? '£${booking.totalPrice.toStringAsFixed(2)}'
        : '${booking.currency} ${booking.totalPrice.toStringAsFixed(2)}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.directions_boat_outlined,
                    color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(booking.cruiseTitle, style: AppTextStyles.h4),
                ),
                _buildStatusChip(booking.status),
              ],
            ),
            const SizedBox(height: 10),
            if (booking.shipName.isNotEmpty)
              Text(booking.shipName, style: AppTextStyles.bodyMedium),
            if (booking.departurePort.isNotEmpty)
              _carBookingRow(
                Icons.location_on_outlined,
                'Departure',
                booking.departurePort,
              ),
            _carBookingRow(
              Icons.calendar_today_outlined,
              'Sailing',
              DateFormat('d MMM yyyy').format(booking.selectedDate),
            ),
            _carBookingRow(
                Icons.meeting_room_outlined, 'Cabin', booking.cabinName),
            _carBookingRow(
              Icons.people_outline,
              'Guests',
              '${booking.guestCount}',
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ref: ${booking.bookingReference}',
                    style: AppTextStyles.caption,
                  ),
                ),
                Text(amount, style: AppTextStyles.price),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarBookings({
    required IconData icon,
    required String label,
  }) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const SizedBox(height: 14),
          _buildStatusTabs(),
          const SizedBox(height: 10),
          Expanded(
            child: TabBarView(
              children: [
                _buildCarBookingsForStatus(
                  icon: icon,
                  label: label,
                  status: 'upcoming',
                ),
                _buildCarBookingsForStatus(
                  icon: icon,
                  label: label,
                  status: 'cancelled',
                ),
                _buildCarBookingsForStatus(
                  icon: icon,
                  label: label,
                  status: 'finished',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarBookingsForStatus({
    required IconData icon,
    required String label,
    required String status,
  }) {
    if (_carBookingsLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_carBookingsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _carBookingsError!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _loadCarBookings,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final today = DateUtils.dateOnly(DateTime.now());
    final bookings = _carBookings.where((booking) {
      final cancelled = booking.status.toLowerCase().contains('cancel');
      if (status == 'cancelled') return cancelled;
      if (cancelled) return false;
      final returnDate = booking.returnDate;
      final isFinished =
          returnDate != null && DateUtils.dateOnly(returnDate).isBefore(today);
      return status == 'finished' ? isFinished : !isFinished;
    }).toList(growable: false);
    if (bookings.isEmpty) {
      return _buildServiceEmptyState(icon: icon, label: label, status: status);
    }
    return _buildCarBookingList(bookings);
  }

  Widget _buildCarBookingList(List<CarHireBooking> bookings) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) => _buildCarBookingCard(bookings[index]),
    );
  }

  Widget _buildCarBookingCard(CarHireBooking booking) {
    final dates = booking.pickupDate != null && booking.returnDate != null
        ? '${DateFormat('d MMM yyyy').format(booking.pickupDate!)} - '
            '${DateFormat('d MMM yyyy').format(booking.returnDate!)}'
        : 'Dates unavailable';
    final total = booking.currency.toUpperCase() == 'GBP'
        ? '£${booking.total.toStringAsFixed(2)}'
        : '${booking.currency} ${booking.total.toStringAsFixed(2)}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.directions_car,
                      color: AppColors.textOnPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(booking.vehicleName, style: AppTextStyles.h4),
                      if (booking.companyName.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(booking.companyName,
                            style: AppTextStyles.bodySmall),
                      ],
                    ],
                  ),
                ),
                _buildStatusChip(booking.status),
              ],
            ),
            const SizedBox(height: 16),
            if (booking.pickupLocation.isNotEmpty)
              _carBookingRow(
                Icons.location_on_outlined,
                'Pick-up',
                booking.pickupLocation,
              ),
            if (booking.dropoffLocation.isNotEmpty)
              _carBookingRow(
                Icons.location_on_outlined,
                'Drop-off',
                booking.dropoffLocation,
              ),
            _carBookingRow(Icons.calendar_today_outlined, 'Dates', dates),
            _carBookingRow(
              Icons.schedule_outlined,
              'Duration',
              '${booking.rentalDays} day${booking.rentalDays == 1 ? '' : 's'}',
            ),
            if (booking.extras.isNotEmpty)
              _carBookingRow(
                Icons.add_circle_outline,
                'Extras',
                booking.extras.join(', '),
              ),
            const Divider(height: 24),
            Row(
              children: [
                Text('Total', style: AppTextStyles.bodyLarge),
                const Spacer(),
                Text(total, style: AppTextStyles.price),
              ],
            ),
            const SizedBox(height: 8),
            Text('Reference: ${booking.reference}',
                style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }

  Widget _carBookingRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 72,
            child: Text(label, style: AppTextStyles.bodySmall),
          ),
          Expanded(child: Text(value, style: AppTextStyles.bodyMedium)),
        ],
      ),
    );
  }

  Widget _buildStatusTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.textOnPrimary,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle:
            AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
        tabs: const [
          Tab(text: 'Upcoming'),
          Tab(text: 'Cancelled'),
          Tab(text: 'Finished'),
        ],
      ),
    );
  }

  Widget _buildServiceEmptyState({
    required IconData icon,
    required String label,
    required String status,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 56,
                color: AppColors.textSecondary.withValues(alpha: 0.6)),
            const SizedBox(height: 16),
            Text(
              'No $status $label bookings',
              style: AppTextStyles.h4.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '$label bookings will appear here when available',
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioHeader(List<Booking> bookings) {
    final confirmedCount = bookings
        .where((booking) => booking.status.toLowerCase() == 'confirmed')
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryLight],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.textOnPrimary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Travel Portfolio',
                    style: AppTextStyles.bodySmall.copyWith(
                      letterSpacing: 0.35,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$confirmedCount confirmed of ${bookings.length} booking${bookings.length == 1 ? '' : 's'}',
                    style: AppTextStyles.h4.copyWith(
                      fontWeight: FontWeight.w700,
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

  Widget _buildBookingList(List<Booking> bookings, {required bool showCancel}) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.airplane_ticket_outlined,
              size: 56,
              color: AppColors.textSecondary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              'No trips here yet',
              style: AppTextStyles.h4.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bookings will appear in this section when available',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final booking = bookings[index];
        final isDownloading = _downloadingIds.contains(booking.id);
        final isSelected = _selectedBookingId == booking.id;
        final isHovered = _hoveredBookingId == booking.id;

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hoveredBookingId = booking.id),
          onExit: (_) => setState(() => _hoveredBookingId = null),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.background, AppColors.surface],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isSelected
                    ? AppColors.accentDark
                    : (isHovered
                        ? AppColors.primary.withValues(alpha: 0.35)
                        : AppColors.border),
                width: isSelected ? 1.7 : 1.15,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : AppColors.primary.withValues(alpha: 0.06),
                  blurRadius: isSelected ? 20 : 14,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                onTap: () => setState(() => _selectedBookingId = booking.id),
                borderRadius: BorderRadius.circular(24),
                splashColor: AppColors.accent.withValues(alpha: 0.14),
                highlightColor: AppColors.primary.withValues(alpha: 0.04),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryLight,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.flight_rounded,
                              size: 20,
                              color: AppColors.textOnPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  booking.flight.airline.isNotEmpty
                                      ? booking.flight.airline
                                      : 'Flight booking',
                                  style: AppTextStyles.h4.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  booking.flight.flightCode.isNotEmpty
                                      ? booking.flight.flightCode
                                      : 'Trip reference',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textSecondary,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _buildStatusChip(booking.status),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Departure',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    booking.flight.origin.isEmpty
                                        ? '—'
                                        : booking.flight.origin,
                                    style: AppTextStyles.bodyLarge.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    DateFormat('dd MMM')
                                        .format(booking.flight.departureTime),
                                    style: AppTextStyles.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('HH:mm')
                                        .format(booking.flight.departureTime),
                                    style: AppTextStyles.h4.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: Column(
                                children: [
                                  Text(
                                    booking.flight.duration.isNotEmpty
                                        ? booking.flight.duration
                                        : 'Flight time',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        width: 20,
                                        height: 1,
                                        color: AppColors.border,
                                      ),
                                      const Padding(
                                        padding:
                                            EdgeInsets.symmetric(horizontal: 7),
                                        child: Icon(
                                          Icons.flight_takeoff_rounded,
                                          size: 16,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      Container(
                                        width: 20,
                                        height: 1,
                                        color: AppColors.border,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    booking.flight.stopsText,
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Destination',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    booking.flight.destination.isEmpty
                                        ? '—'
                                        : booking.flight.destination,
                                    style: AppTextStyles.bodyLarge.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    DateFormat('dd MMM')
                                        .format(booking.flight.arrivalTime),
                                    style: AppTextStyles.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('HH:mm')
                                        .format(booking.flight.arrivalTime),
                                    style: AppTextStyles.h4.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _TripMetaChip(
                            icon: Icons.confirmation_number_outlined,
                            label: 'PNR ${booking.pnr}',
                          ),
                          const Spacer(),
                          if (booking.flight.aircraft.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Text(
                                booking.flight.aircraft,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          TextButton.icon(
                            onPressed: () => _viewBookingDetails(booking),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.06),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.14),
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                            ),
                            label: Text(
                              'View',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (showCancel) ...[
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _cancellingIds.contains(booking.id)
                                  ? null
                                  : () => _cancelBooking(booking),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                                backgroundColor:
                                    AppColors.error.withValues(alpha: 0.08),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color:
                                        AppColors.error.withValues(alpha: 0.2),
                                  ),
                                ),
                              ),
                              icon: _cancellingIds.contains(booking.id)
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.error,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.cancel_outlined,
                                      size: 18,
                                    ),
                              label: Text(
                                _cancellingIds.contains(booking.id)
                                    ? 'Cancelling...'
                                    : 'Cancel',
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (showCancel) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () =>
                                _showChangeFlightSheet(context, booking),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.06),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.14),
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.swap_horiz_outlined,
                              size: 18,
                            ),
                            label: Text(
                              'Change flight',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (booking.status.toLowerCase().contains('cancel')) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _copyAndRebook(booking),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.accent,
                              backgroundColor:
                                  AppColors.accent.withValues(alpha: 0.12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color:
                                      AppColors.accent.withValues(alpha: 0.3),
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.copy_all,
                              size: 18,
                            ),
                            label: Text(
                              'Copy & Rebook',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_scheduleChanges[booking.id] == true) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_outlined,
                                color: AppColors.warning,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Schedule change by airline',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () => _viewScheduleChange(booking),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.warning,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                                icon: const Icon(Icons.visibility, size: 16),
                                label: Text(
                                  'View schedule change',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.divider, height: 1),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total trip',
                                style: AppTextStyles.caption.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '£${booking.totalPrice.toStringAsFixed(0)}',
                                style: AppTextStyles.price,
                              ),
                            ],
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: isDownloading
                                ? null
                                : () => _downloadConfirmation(booking),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.06),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.14),
                                ),
                              ),
                            ),
                            icon: isDownloading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : const Icon(Icons.download_rounded, size: 18),
                            label: Text(
                              isDownloading ? 'Downloading...' : 'E-ticket',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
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
      },
    );
  }

  Future<void> _viewBookingDetails(Booking booking) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BookingDetailsSheet(booking: booking),
    );
  }

  Widget _buildStatusChip(String status) {
    final lower = status.toLowerCase();
    final isCancelled = lower.contains('cancel');
    final isConfirmed = lower == 'confirmed';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isCancelled
            ? AppColors.error.withValues(alpha: 0.12)
            : isConfirmed
                ? AppColors.success.withValues(alpha: 0.12)
                : AppColors.warning.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isCancelled
              ? AppColors.error.withValues(alpha: 0.32)
              : isConfirmed
                  ? AppColors.success.withValues(alpha: 0.32)
                  : AppColors.warning.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCancelled
                ? Icons.cancel_rounded
                : isConfirmed
                    ? Icons.check_circle_rounded
                    : Icons.schedule_rounded,
            size: 12,
            color: isCancelled
                ? AppColors.error
                : isConfirmed
                    ? AppColors.success
                    : AppColors.textOnAccent,
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: AppTextStyles.badge.copyWith(
              color: isCancelled
                  ? AppColors.error
                  : isConfirmed
                      ? AppColors.success
                      : AppColors.textOnAccent,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadConfirmation(Booking booking) async {
    if (_downloadingIds.contains(booking.id)) return;

    setState(() => _downloadingIds.add(booking.id));

    try {
      final apiClient = getIt<ApiClient>();
      final response = await apiClient.dio.get<dynamic>(
        AppConstants.eTicketDownload.replaceAll('{id}', booking.id.toString()),
        options: Options(responseType: ResponseType.bytes),
      );

      final bytes =
          response.data as List<int>? ?? (response.data as Uint8List?);
      if (bytes == null || bytes.isEmpty) {
        throw Exception(
            'Booking confirmation is empty. Please try again later.');
      }

      final directory = await getApplicationDocumentsDirectory();
      final safeRef =
          (booking.pnr.isNotEmpty ? booking.pnr : booking.id.toString())
              .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${directory.path}/booking_confirmation_$safeRef.html');
      await file.writeAsBytes(bytes);
      await OpenFilex.open(file.path);
    } on DioException catch (e) {
      if (!mounted) return;
      final status = e.response?.statusCode;
      if (status == 404) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Booking confirmation is not available yet. It may take a few minutes after payment.')),
        );
      } else if (status == 401 || status == 403) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Please log in again to download your booking confirmation.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Unable to download confirmation right now (status $status). Please try again later.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Failed to download booking confirmation: ${e.toString().replaceFirst('Exception: ', '')}')),
      );
    } finally {
      if (mounted) {
        setState(() => _downloadingIds.remove(booking.id));
      }
    }
  }

  Future<void> _cancelBooking(Booking booking) async {
    final now = DateTime.now();
    final departure = booking.flight.departureTime;
    final hoursToDeparture = departure.difference(now).inHours;

    String refundPolicy;
    String refundAmount;
    if (booking.status.toLowerCase() == 'confirmed' && hoursToDeparture > 24) {
      refundPolicy = 'Full refund';
      refundAmount = '£${booking.totalPrice.toStringAsFixed(2)}';
    } else if (booking.status.toLowerCase() == 'confirmed' &&
        hoursToDeparture > 0) {
      refundPolicy = 'Partial refund';
      final refundValue = booking.totalPrice * 0.8;
      refundAmount = '£${refundValue.toStringAsFixed(2)}';
    } else {
      refundPolicy = 'Non-refundable';
      refundAmount = '0.00';
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: AppColors.error),
        title: Text(
          'Cancel booking ${booking.pnr.isNotEmpty ? booking.pnr : booking.id.toString()}?',
          style: AppTextStyles.h4,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This action cannot be undone.',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Refund policy',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    refundPolicy,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Estimated refund: $refundAmount',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (!mounted) return;
    setState(() => _cancellingIds.add(booking.id));

    try {
      final repo = context.read<BookingRepository>();
      await repo.cancelBooking(booking.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            refundPolicy == 'Non-refundable'
                ? 'Booking cancelled. No refund applies.'
                : 'Booking cancelled. Refund: $refundAmount',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      context.read<BookingBloc>().add(GetUserBookingsRequested());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cancellation failed: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _cancellingIds.remove(booking.id));
      }
    }
  }

  void _copyAndRebook(Booking booking) {
    final session = getIt<BookingSession>();
    session.reset();

    session.searchCriteria = FlightSearchCriteria(
      origin: booking.flight.origin,
      destination: booking.flight.destination,
      departureDate: booking.flight.departureTime,
      passengers: booking.passengers.isNotEmpty ? booking.passengers.length : 1,
      tripType: 'one-way',
    );

    final travelerMaps = <Map<String, dynamic>>[];
    for (final p in booking.passengers) {
      travelerMaps.add({
        'id': -1,
        'firstName': p.firstName,
        'lastName': p.lastName,
        'passengerType': p.passengerType ?? 0,
        'dateOfBirth': p.dateOfBirth?.toIso8601String(),
        'nationality': p.country,
        'passportNumber': p.passportNumber,
        'passportExpiry': p.passportExpiry?.toIso8601String(),
      });
    }
    session.selectedTravelers = travelerMaps.isNotEmpty ? travelerMaps : null;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Booking details copied. Search to rebook.'),
        backgroundColor: AppColors.success,
      ),
    );

    context.push(AppRoutes.flightSearch);
  }

  void _viewScheduleChange(Booking booking) {
    context.push(AppRoutes.scheduleChange, extra: booking);
  }

  void _showChangeFlightSheet(BuildContext context, Booking booking) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.5,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: FlightScheduleChangeScreen(booking: booking),
        ),
      ),
    );
  }
}

class _TripMetaChip extends StatelessWidget {
  const _TripMetaChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingDetailsSheet extends StatelessWidget {
  const _BookingDetailsSheet({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final flight = booking.flight;
    final lower = booking.status.toLowerCase();
    final isCancelled = lower.contains('cancel');
    final isConfirmed = lower == 'confirmed';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Booking Details',
                        style: AppTextStyles.h3,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'PNR ${booking.pnr}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isCancelled
                        ? AppColors.error.withValues(alpha: 0.12)
                        : isConfirmed
                            ? AppColors.success.withValues(alpha: 0.12)
                            : AppColors.warning.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isCancelled
                          ? AppColors.error.withValues(alpha: 0.32)
                          : isConfirmed
                              ? AppColors.success.withValues(alpha: 0.32)
                              : AppColors.warning.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    booking.status,
                    style: AppTextStyles.badge.copyWith(
                      color: isCancelled
                          ? AppColors.error
                          : isConfirmed
                              ? AppColors.success
                              : AppColors.textOnAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: 8),
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailRow(
                    label: 'Flight',
                    value: '${flight.airline} ${flight.flightCode}'),
                _DetailRow(
                    label: 'Route',
                    value: '${flight.origin} → ${flight.destination}'),
                _DetailRow(
                  label: 'Departure',
                  value:
                      '${DateFormat('dd MMM yyyy').format(flight.departureTime)} at ${DateFormat('HH:mm').format(flight.departureTime)}',
                ),
                _DetailRow(
                  label: 'Arrival',
                  value:
                      '${DateFormat('dd MMM yyyy').format(flight.arrivalTime)} at ${DateFormat('HH:mm').format(flight.arrivalTime)}',
                ),
                _DetailRow(label: 'Duration', value: flight.duration),
                _DetailRow(label: 'Stops', value: flight.stopsText),
                if (flight.aircraft.isNotEmpty)
                  _DetailRow(label: 'Aircraft', value: flight.aircraft),
                const SizedBox(height: 8),
                const Divider(color: AppColors.divider, height: 1),
                const SizedBox(height: 8),
                _DetailRow(
                  label: 'Travellers',
                  value: '${booking.passengers.length}',
                ),
                if (booking.passengers.isNotEmpty)
                  ...booking.passengers.map(
                    (p) => Padding(
                      padding:
                          const EdgeInsets.only(left: 12, top: 4, bottom: 4),
                      child: Text(
                        p.fullName,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                if (booking.contactEmail.isNotEmpty)
                  _DetailRow(label: 'Email', value: booking.contactEmail),
                if (booking.contactPhone.isNotEmpty)
                  _DetailRow(label: 'Phone', value: booking.contactPhone),
                const SizedBox(height: 8),
                const Divider(color: AppColors.divider, height: 1),
                const SizedBox(height: 8),
                _DetailRow(
                  label: 'Total Paid',
                  value: '£${booking.totalPrice.toStringAsFixed(2)}',
                  valueStyle: AppTextStyles.price,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: valueStyle ?? AppTextStyles.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
