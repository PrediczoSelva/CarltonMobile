import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../device/device_id_provider.dart';
import '../localization/locale_notifier.dart';
import '../network/api_client.dart';
import '../network/weather_api_client.dart';
import '../theme/theme_notifier.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource_impl.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/booking/data/datasources/booking_remote_datasource.dart';
import '../../features/booking/data/datasources/booking_remote_datasource_impl.dart';
import '../../features/booking/data/repositories/booking_repository_impl.dart';
import '../../features/booking/domain/entities/booking_session.dart';
import '../../features/booking/domain/repositories/booking_repository.dart';
import '../../features/booking/presentation/bloc/booking_bloc.dart';
import '../../features/flight/data/datasources/flight_remote_datasource.dart';
import '../../features/flight/data/datasources/flight_remote_datasource_impl.dart';
import '../../features/flight/data/repositories/flight_repository_impl.dart';
import '../../features/flight/domain/repositories/flight_repository.dart';
import '../../features/flight/presentation/bloc/flight_bloc.dart';
import '../../features/cruise/data/repositories/cruise_repository.dart';
import '../../features/cruise/data/repositories/cruise_repository_impl.dart';
import '../../features/cruise/data/repositories/cruise_booking_repository.dart';
import '../../features/cruise/domain/entities/cruise_booking_session.dart';
import '../../features/car/data/repositories/car_repository.dart';
import '../../features/car/data/repositories/car_repository_impl.dart';
import '../../features/hotel/data/repositories/hotel_repository.dart';
import '../../features/hotel/data/repositories/hotel_repository_impl.dart';
import '../../features/payment/data/datasources/payment_remote_datasource.dart';
import '../../features/payment/data/datasources/payment_remote_datasource_impl.dart';
import '../../features/payment/data/repositories/payment_repository_impl.dart';
import '../../features/payment/domain/repositories/payment_repository.dart';
import '../../features/wallet/data/datasources/wallet_remote_datasource.dart';
import '../../features/wallet/data/datasources/wallet_remote_datasource_impl.dart';
import '../../features/wallet/data/repositories/wallet_repository_impl.dart';
import '../../features/weather/data/datasources/weather_remote_datasource_impl.dart';
import '../../features/weather/data/repositories/weather_repository_impl.dart';
import '../../features/weather/domain/repositories/weather_repository.dart';
import '../../features/wallet/domain/repositories/wallet_repository.dart';
import '../../features/wallet/presentation/bloc/wallet_bloc.dart';

final GetIt getIt = GetIt.instance;

/// Registers app-wide singletons. Called once from `main.dart` before
/// `runApp`. Feature modules register their own repositories/blocs here
/// too, e.g. `getIt.registerFactory(() => FlightSearchBloc(getIt()));`
Future<void> setupDependencyInjection() async {
  // Storage (used for user preferences, non-auth data)
  getIt.registerLazySingleton<FlutterSecureStorage>(
      () => const FlutterSecureStorage());
  getIt.registerLazySingleton<DeviceIdProvider>(
    () => PersistentDeviceIdProvider(getIt<FlutterSecureStorage>()),
  );

  // Theme
  getIt.registerLazySingleton<ThemeNotifier>(() => ThemeNotifier());
  getIt.registerLazySingleton<LocaleNotifier>(() => LocaleNotifier());

  // Networking
  getIt.registerLazySingleton<ApiClient>(
    () => ApiClient(secureStorage: getIt<FlutterSecureStorage>()),
  );

  // Auth
  getIt.registerLazySingleton<AuthRemoteDatasource>(
    () => AuthRemoteDatasourceImpl(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDatasource: getIt<AuthRemoteDatasource>(),
      secureStorage: getIt<FlutterSecureStorage>(),
    ),
  );
  getIt.registerFactory<AuthBloc>(
    () => AuthBloc(authRepository: getIt<AuthRepository>()),
  );

  // Flight
  getIt.registerLazySingleton<FlightRemoteDatasource>(
    () => FlightRemoteDatasourceImpl(
      getIt<ApiClient>(),
      getIt<DeviceIdProvider>(),
    ),
  );
  getIt.registerLazySingleton<FlightRepository>(
    () => FlightRepositoryImpl(getIt<FlightRemoteDatasource>()),
  );
  getIt.registerFactory<FlightSearchBloc>(
    () => FlightSearchBloc(getIt<FlightRepository>()),
  );

  // Hotels
  getIt.registerLazySingleton<HotelRepository>(
    () => HotelRepositoryImpl(getIt<ApiClient>()),
  );

  // Cruises
  getIt.registerLazySingleton<CruiseRepository>(
    () => CruiseRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<CruiseBookingRepository>(
    () => CruiseBookingRepository(getIt<ApiClient>()),
  );
  getIt.registerSingleton<CruiseBookingSession>(CruiseBookingSession());

  // Cars
  getIt.registerLazySingleton<CarRepository>(
    () => CarRepositoryImpl(getIt<ApiClient>()),
  );

  // Weather (Open-Meteo - third party, uses its own Dio)
  getIt.registerLazySingleton<WeatherApiClient>(() => WeatherApiClient());
  getIt.registerLazySingleton<WeatherRemoteDatasource>(
    () => WeatherRemoteDatasourceImpl(getIt<WeatherApiClient>().dio),
  );
  getIt.registerLazySingleton<WeatherRepository>(
    () => WeatherRepositoryImpl(getIt<WeatherRemoteDatasource>()),
  );

  // Booking
  getIt.registerLazySingleton<BookingRemoteDatasource>(
    () => BookingRemoteDatasourceImpl(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<BookingRepository>(
    () => BookingRepositoryImpl(getIt<BookingRemoteDatasource>()),
  );
  getIt.registerSingleton<BookingSession>(BookingSession());
  getIt.registerFactory<BookingBloc>(
    () => BookingBloc(getIt<BookingRepository>()),
  );

  // Payment
  getIt.registerLazySingleton<PaymentRemoteDatasource>(
    () => PaymentRemoteDatasourceImpl(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PaymentRepository>(
    () => PaymentRepositoryImpl(getIt<PaymentRemoteDatasource>()),
  );

  // Wallet
  getIt.registerLazySingleton<WalletRemoteDatasource>(
    () => WalletRemoteDatasourceImpl(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<WalletRepository>(
    () => WalletRepositoryImpl(getIt<WalletRemoteDatasource>()),
  );
  getIt.registerFactory<WalletBloc>(
    () => WalletBloc(getIt<WalletRepository>()),
  );

  await getIt<ApiClient>().restoreCookies();
}
