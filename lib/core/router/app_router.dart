import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/injection.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/mfa_verification_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/booking/presentation/bloc/booking_bloc.dart';
import '../../features/booking/domain/entities/booking.dart';
import '../../features/booking/presentation/screens/booking_confirmation_screen.dart';
import '../../features/booking/presentation/screens/booking_summary_screen.dart';
import '../../features/booking/presentation/screens/service_pack_selection_screen.dart';
import '../../features/booking/presentation/screens/card_payment_screen.dart';
import '../../features/booking/presentation/screens/wallet_payment_screen.dart';
import '../../features/booking/presentation/screens/paypal_payment_screen.dart';
import '../../features/booking/presentation/screens/barclays_payment_screen.dart';
import '../../features/booking/presentation/screens/crypto_payment_screen.dart';
import '../../features/booking/presentation/screens/flight_schedule_change_screen.dart';
import '../../features/booking/presentation/screens/schedule_change_screen.dart';
import '../../features/booking/presentation/screens/payment_method_selection_screen.dart';
import '../../features/booking/presentation/screens/payment_processing_screen.dart';
import '../../features/booking/presentation/screens/passenger_details_screen.dart';
import '../../features/flight/presentation/bloc/flight_bloc.dart';
import '../../features/flight/presentation/screens/flight_results_screen.dart';
import '../../features/flight/presentation/screens/flight_search_screen.dart';
import '../../features/home/presentation/screens/messages_screen.dart';
import '../../features/home/presentation/screens/notifications_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/cruise/presentation/screens/cruise_results_screen.dart';
import '../../features/cruise/presentation/screens/cruise_details_screen.dart';
import '../../features/cruise/presentation/screens/cruise_booking_screen.dart';
import '../../features/cruise/presentation/screens/cruise_barclaycard_screen.dart';
import '../../features/cruise/presentation/screens/cruise_guest_details_screen.dart';
import '../../features/cruise/presentation/screens/cruise_payment_screen.dart';
import '../../features/cruise/presentation/screens/cruise_confirmation_screen.dart';
import '../../features/cruise/domain/entities/cruise.dart';
import '../../features/car/presentation/screens/car_results_screen.dart';
import '../../features/car/presentation/screens/car_details_screen.dart';
import '../../features/car/presentation/screens/car_extras_screen.dart';
import '../../features/car/presentation/screens/car_guest_details_screen.dart';
import '../../features/car/presentation/screens/car_payment_screen.dart';
import '../../features/car/presentation/screens/car_confirmation_screen.dart';
import '../../features/car/domain/entities/car_vehicle.dart';
import '../../features/car/domain/entities/car_search_criteria.dart';
import '../../features/hotel/presentation/screens/hotel_results_screen.dart';
import '../../features/hotel/presentation/screens/hotel_details_screen.dart';
import '../../features/hotel/presentation/screens/hotel_room_selection_screen.dart';
import '../../features/hotel/presentation/screens/hotel_guest_details_screen.dart';
import '../../features/hotel/presentation/screens/hotel_availability_screen.dart';
import '../../features/hotel/presentation/screens/hotel_payment_screen.dart';
import '../../features/hotel/presentation/screens/hotel_confirmation_screen.dart';
import '../../features/hotel/domain/entities/hotel_search_criteria.dart';
import '../../features/leisure_plan/presentation/screens/leisure_plan_screen.dart';
import '../../features/my_trips/presentation/screens/my_trips_screen.dart';
import '../../features/profile/presentation/screens/personal_details_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/profile/presentation/screens/help_support_screen.dart';
import '../../features/wallet/presentation/screens/wallet_screen.dart';
import '../../l10n/app_localizations.dart';
import '../../features/travel_plan/presentation/screens/travel_plan_screen.dart';
import '../../features/travel_plan/presentation/screens/plan_new_trip_screen.dart';

abstract class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const mfa = '/mfa';
  static const signup = '/signup';
  static const home = '/home';
  static const profile = '/profile';
  static const personalDetails = '/profile/personal-details';
  static const settings = '/profile/settings';
  static const wallet = '/profile/wallet';
  static const leisurePlan = '/profile/leisure-plan';
  static const flightSearch = '/flights/search';
  static const flightResults = '/flights/results';
  static const passengerDetails = '/booking/passenger-details';
  static const bookingSummary = '/booking/summary';
  static const servicePackSelection = '/booking/service-pack';
  static const paymentMethodSelection = '/booking/payment-method';
  static const cardPayment = '/booking/payment/card';
  static const walletPayment = '/booking/payment/wallet';
  static const paypalPayment = '/booking/payment/paypal';
  static const barclaysPayment = '/booking/payment/barclays';
  static const cryptoPayment = '/booking/payment/crypto';
  static const paymentProcessing = '/booking/payment/process';
  static const bookingConfirmation = '/booking/confirmation';
  static const hotelGuestDetails = '/hotels/checkout/guest';
  static const hotelAvailability = '/hotels/checkout/availability';
  static const hotelPayment = '/hotels/checkout/payment';
  static const hotelConfirmation = '/hotels/checkout/confirmation';
  static const myTrips = '/my-trips';
  static const scheduleChange = '/my-trips/schedule-change';
  static const messages = '/messages';
  static const notifications = '/notifications';
  static const helpSupport = '/help-support';
  static const travelPlan = '/travel-plan';
  static const travelPlanCreate = '/travel-plan/create';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.mfa,
      builder: (context, state) => const MfaVerificationScreen(),
    ),
    GoRoute(
      path: AppRoutes.signup,
      builder: (context, state) => const SignupScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) {
        return MainShell(child: child);
      },
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.flightSearch,
          builder: (context, state) => BlocProvider(
            create: (_) => getIt<FlightSearchBloc>(),
            child: const FlightSearchScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.flightResults,
          builder: (context, state) => const FlightResultsScreen(),
        ),
        GoRoute(
          path: '/hotels/results',
          builder: (context, state) {
            final args = state.extra;
            if (args is! HotelSearchResultArgs) {
              return const Scaffold(
                body: Center(
                    child: Text('Hotel search results are unavailable.')),
              );
            }
            return HotelResultsScreen(args: args);
          },
        ),
        GoRoute(
          path: '/hotels/:hotelId',
          builder: (context, state) {
            final hotelId = state.pathParameters['hotelId'] ?? '';
            final criteria = state.extra is HotelSearchCriteria
                ? state.extra as HotelSearchCriteria
                : HotelSearchCriteria(
                    destination: '',
                    checkIn: DateTime.now().add(const Duration(days: 7)),
                    checkOut: DateTime.now().add(const Duration(days: 10)),
                    adults: 1,
                    children: 0,
                    rooms: 1,
                  );
            return HotelDetailsScreen(hotelId: hotelId, criteria: criteria);
          },
        ),
        GoRoute(
          path: '/hotels/:hotelId/rooms',
          builder: (context, state) {
            final hotelId = state.pathParameters['hotelId'] ?? '';
            final hotelName = state.uri.queryParameters['hotelName'] ?? 'Hotel';
            final criteria = state.extra is HotelSearchCriteria
                ? state.extra as HotelSearchCriteria
                : HotelSearchCriteria(
                    destination: '',
                    checkIn: DateTime.now().add(const Duration(days: 7)),
                    checkOut: DateTime.now().add(const Duration(days: 10)),
                    adults: 1,
                    children: 0,
                    rooms: 1,
                  );
            return HotelRoomSelectionScreen(
              hotelId: hotelId,
              hotelName: hotelName,
              criteria: criteria,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.hotelGuestDetails,
          builder: (context, state) => const HotelGuestDetailsScreen(),
        ),
        GoRoute(
          path: AppRoutes.hotelAvailability,
          builder: (context, state) => const HotelAvailabilityScreen(),
        ),
        GoRoute(
          path: AppRoutes.hotelPayment,
          builder: (context, state) => const HotelPaymentScreen(),
        ),
        GoRoute(
          path: AppRoutes.hotelConfirmation,
          builder: (context, state) => const HotelConfirmationScreen(),
        ),
        GoRoute(
          path: '/cruises/results',
          builder: (context, state) {
            final args = state.extra;
            if (args is! CruiseSearchResultArgs) {
              return const Scaffold(
                body: Center(
                    child: Text('Cruise search results are unavailable.')),
              );
            }
            return CruiseResultsScreen(args: args);
          },
        ),
        GoRoute(
          path: '/cruises/booking',
          builder: (context, state) => const CruiseBookingScreen(),
        ),
        GoRoute(
          path: '/cruises/booking/guests',
          builder: (context, state) => const CruiseGuestDetailsScreen(),
        ),
        GoRoute(
          path: '/cruises/booking/payment',
          builder: (context, state) => const CruisePaymentScreen(),
        ),
        GoRoute(
          path: '/cruises/booking/barclaycard',
          builder: (context, state) => const CruiseBarclaycardScreen(),
        ),
        GoRoute(
          path: '/cruises/booking/confirmation',
          builder: (context, state) => const CruiseConfirmationScreen(),
        ),
        GoRoute(
          path: '/cruises/:cruiseId',
          builder: (context, state) {
            final cruise = state.extra;
            if (cruise is CruiseDetailsArgs) {
              return CruiseDetailsScreen(
                cruise: cruise.cruise,
                guests: cruise.guests,
                cabinsCount: cruise.cabinsCount,
              );
            }
            if (cruise is! Cruise) {
              return const Scaffold(
                body: Center(child: Text('Cruise details are unavailable.')),
              );
            }
            return CruiseDetailsScreen(cruise: cruise);
          },
        ),
        GoRoute(
          path: '/return',
          builder: (context, state) =>
              CruisePaymentReturnScreen(uri: state.uri),
        ),
        GoRoute(
          path: '/cars/results',
          builder: (context, state) {
            final args = state.extra;
            if (args is! CarSearchResultArgs) {
              return const Scaffold(
                body:
                    Center(child: Text('Car search results are unavailable.')),
              );
            }
            return CarResultsScreen(args: args);
          },
        ),
        GoRoute(
          path: '/cars/:carId',
          builder: (context, state) {
            final extra = state.extra;
            if (extra is Map<String, dynamic>) {
              final car = extra['car'] as CarVehicle?;
              final criteria = extra['criteria'] as CarSearchCriteria?;
              if (car != null && criteria != null) {
                return CarDetailsScreen(car: car, criteria: criteria);
              }
            }
            return const Scaffold(
              body: Center(child: Text('Car details are unavailable.')),
            );
          },
        ),
        GoRoute(
          path: '/car-search/:carId/extras',
          builder: (context, state) {
            final extra = state.extra;
            if (extra is Map<String, dynamic>) {
              final car = extra['car'] as CarVehicle?;
              final criteria = extra['criteria'] as CarSearchCriteria?;
              if (car != null && criteria != null) {
                return CarExtrasScreen(car: car, criteria: criteria);
              }
            }
            return const Scaffold(
              body: Center(child: Text('Car extras are unavailable.')),
            );
          },
        ),
        GoRoute(
          path: '/car-search/checkout/guest',
          builder: (context, state) {
            final extra = state.extra;
            if (extra is Map<String, dynamic>) {
              return CarGuestDetailsScreen(
                car: extra['car'] as CarVehicle?,
                criteria: extra['criteria'] as CarSearchCriteria?,
                total: (extra['total'] as num?)?.toDouble(),
                extras: extra['extras'] is List
                    ? (extra['extras'] as List).whereType<String>().toList()
                    : const [],
              );
            }
            return const CarGuestDetailsScreen();
          },
        ),
        GoRoute(
          path: '/car-search/checkout/payment',
          builder: (context, state) {
            final extra = state.extra;
            if (extra is Map<String, dynamic>) {
              return CarPaymentScreen(
                car: extra['car'] as CarVehicle?,
                criteria: extra['criteria'] as CarSearchCriteria?,
                total: (extra['total'] as num?)?.toDouble(),
                extras: extra['extras'] is List
                    ? (extra['extras'] as List).whereType<String>().toList()
                    : const [],
                guest: extra.map((key, value) => MapEntry(key, '$value')),
              );
            }
            return const CarPaymentScreen();
          },
        ),
        GoRoute(
          path: '/car-search/confirmation',
          builder: (context, state) {
            final extra = state.extra;
            if (extra is Map<String, dynamic>) {
              return CarConfirmationScreen(
                booking: extra['booking'] is Map<String, dynamic>
                    ? Map<String, dynamic>.from(extra['booking'] as Map)
                    : const {},
                car: extra['car'] as CarVehicle?,
                criteria: extra['criteria'] as CarSearchCriteria?,
                total: (extra['total'] as num?)?.toDouble(),
                extras: extra['extras'] is List
                    ? (extra['extras'] as List).whereType<String>().toList()
                    : const [],
                guest: extra['guest'] is Map
                    ? (extra['guest'] as Map).map(
                        (key, value) => MapEntry('$key', '$value'),
                      )
                    : const {},
                last4: extra['last4'] as String?,
              );
            }
            return const CarConfirmationScreen();
          },
        ),
        GoRoute(
          path: AppRoutes.myTrips,
          builder: (context, state) => BlocProvider(
            create: (_) => getIt<BookingBloc>(),
            child: const MyTripsScreen(),
          ),
        ),
        GoRoute(
          path: '/my-trips/:bookingId/schedule-change',
          builder: (context, state) {
            final booking = state.extra;
            if (booking is! Booking) {
              return const Scaffold(
                body: Center(child: Text('Booking details are unavailable.')),
              );
            }
            return FlightScheduleChangeScreen(booking: booking);
          },
        ),
        GoRoute(
          path: AppRoutes.scheduleChange,
          builder: (context, state) {
            final booking = state.extra;
            if (booking is! Booking) {
              return const Scaffold(
                body: Center(child: Text('Booking details are unavailable.')),
              );
            }
            return ScheduleChangeScreen(booking: booking);
          },
        ),
        GoRoute(
          path: AppRoutes.helpSupport,
          builder: (context, state) => const HelpSupportScreen(),
        ),
        GoRoute(
          path: AppRoutes.travelPlan,
          builder: (context, state) => const TravelPlanScreen(),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => const ProfileScreen(),
          routes: [
            GoRoute(
              path: 'personal-details',
              builder: (context, state) => const PersonalDetailsScreen(),
            ),
            GoRoute(
              path: 'settings',
              builder: (context, state) => const SettingsScreen(),
            ),
            GoRoute(
              path: 'wallet',
              builder: (context, state) => const WalletScreen(),
            ),
            GoRoute(
              path: 'leisure-plan',
              builder: (context, state) => const LeisurePlanPage(),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.passengerDetails,
          builder: (context, state) => const PassengerDetailsScreen(),
        ),
        GoRoute(
          path: AppRoutes.bookingSummary,
          builder: (context, state) => const BookingSummaryScreen(),
        ),
        GoRoute(
          path: AppRoutes.servicePackSelection,
          builder: (context, state) => const ServicePackSelectionScreen(),
        ),
        GoRoute(
          path: AppRoutes.paymentMethodSelection,
          builder: (context, state) => const PaymentMethodSelectionScreen(),
        ),
        GoRoute(
          path: AppRoutes.cardPayment,
          builder: (context, state) => const CardPaymentScreen(),
        ),
        GoRoute(
          path: AppRoutes.walletPayment,
          builder: (context, state) => const WalletPaymentScreen(),
        ),
        GoRoute(
          path: AppRoutes.paypalPayment,
          builder: (context, state) => const PayPalPaymentScreen(),
        ),
        GoRoute(
          path: AppRoutes.barclaysPayment,
          builder: (context, state) => const BarclaysPaymentScreen(),
        ),
        GoRoute(
          path: AppRoutes.cryptoPayment,
          builder: (context, state) => const CryptoPaymentScreen(),
        ),
        GoRoute(
          path: AppRoutes.paymentProcessing,
          builder: (context, state) => BlocProvider(
            create: (_) => getIt<BookingBloc>(),
            child: const PaymentProcessingScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.bookingConfirmation,
          builder: (context, state) => const BookingConfirmationScreen(),
        ),
        GoRoute(
          path: AppRoutes.messages,
          builder: (context, state) => const MessagesScreen(),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (context, state) => const NotificationsScreen(),
        ),
      ],
    ),

    GoRoute(
      path: AppRoutes.travelPlanCreate,
      builder: (context, state) => const PlanNewTripScreen(),
    ),
  ],
);

class MainShell extends StatefulWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const _routes = [
    AppRoutes.home,
    AppRoutes.flightSearch,
    AppRoutes.myTrips,
    AppRoutes.profile,
  ];

  @override
  Widget build(BuildContext context) {
    _syncIndexFromRoute(GoRouterState.of(context).uri.toString());
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          GoRouter.of(context).go(_routes[index]);
        },
        items: [
          _NavItem(icon: Icons.home, label: AppLocalizations.of(context)!.home),
          _NavItem(
              icon: Icons.search, label: AppLocalizations.of(context)!.search),
          _NavItem(
              icon: Icons.bookmark_outline,
              label: AppLocalizations.of(context)!.bookings),
          _NavItem(
              icon: Icons.person_outline,
              label: AppLocalizations.of(context)!.myAccount),
        ]
            .map((item) => BottomNavigationBarItem(
                  icon: Icon(item.icon),
                  label: item.label,
                ))
            .toList(),
      ),
    );
  }

  void _syncIndexFromRoute(String route) {
    for (var i = 0; i < _routes.length; i++) {
      if (route == _routes[i] || route.startsWith(_routes[i])) {
        if (_currentIndex != i) {
          setState(() {
            _currentIndex = i;
          });
        }
        return;
      }
    }
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem({required this.icon, required this.label});
}
