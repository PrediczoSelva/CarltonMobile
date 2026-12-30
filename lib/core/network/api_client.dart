import 'dart:convert';
import 'dart:io' show Cookie;

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'package:carlton_leisure_app/core/constants/app_constants.dart';

/// Thin wrapper around [Dio] shared by every feature's repository.
///
/// Handles: base config, cookie-based session management,
/// and centralised error normalisation.
class ApiClient {
  ApiClient({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'X-App-Code': AppConstants.appCode,
        },
      ),
    );

    _dio.interceptors.addAll([
      _cookieInterceptor(),
      if (_kEnableLogging)
        PrettyDioLogger(
          requestHeader: false,
          requestBody: false,
          responseBody: false,
          compact: true,
        ),
    ]);
  }

  late final Dio _dio;
  final FlutterSecureStorage? _secureStorage;
  static const bool _kEnableLogging = true; // flip off for release builds
  static const String _cookieStorageKey = 'api_session_cookies';

  final _cookieJar = <String, String>{};
  final _cookieExpirations = <String, DateTime>{};

  Dio get dio => _dio;

  Interceptor _cookieInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        _removeExpiredCookies();
        if (_cookieJar.isNotEmpty) {
          final cookieHeader =
              _cookieJar.entries.map((e) => '${e.key}=${e.value}').join('; ');
          options.headers['Cookie'] = cookieHeader;
        }
        handler.next(options);
      },
      onResponse: (response, handler) async {
        final cookieHeaders = response.headers['set-cookie'];
        if (cookieHeaders != null) {
          for (final cookie in cookieHeaders) {
            final parsedCookie = Cookie.fromSetCookieValue(cookie);
            final expiresAt = parsedCookie.maxAge != null
                ? DateTime.now().add(Duration(seconds: parsedCookie.maxAge!))
                : parsedCookie.expires;
            final isExpired =
                expiresAt != null && !expiresAt.isAfter(DateTime.now());
            if (parsedCookie.value.isEmpty || isExpired) {
              _cookieJar.remove(parsedCookie.name);
              _cookieExpirations.remove(parsedCookie.name);
              continue;
            }

            _cookieJar[parsedCookie.name] = parsedCookie.value;
            if (expiresAt == null) {
              _cookieExpirations.remove(parsedCookie.name);
            } else {
              _cookieExpirations[parsedCookie.name] = expiresAt;
            }
          }
          await _persistCookies();
        }
        handler.next(response);
      },
      onError: (error, handler) {
        handler.next(error);
      },
    );
  }

  Future<void> restoreCookies() async {
    final storedCookies = await _secureStorage?.read(key: _cookieStorageKey);
    if (storedCookies == null || storedCookies.isEmpty) return;

    final decoded = jsonDecode(storedCookies);
    if (decoded is! Map) {
      throw const FormatException('Stored API session cookies are invalid.');
    }

    final now = DateTime.now();
    for (final entry in decoded.entries) {
      if (entry.value is! Map) continue;
      final cookie = Map<String, dynamic>.from(entry.value as Map);
      final value = cookie['value'];
      if (value is! String || value.isEmpty) continue;

      final expiresAt =
          DateTime.tryParse(cookie['expiresAt']?.toString() ?? '');
      if (expiresAt != null && !expiresAt.isAfter(now)) continue;
      _cookieJar[entry.key.toString()] = value;
      if (expiresAt != null) {
        _cookieExpirations[entry.key.toString()] = expiresAt;
      }
    }

    _removeExpiredCookies();
    await _persistCookies();
  }

  Future<void> clearCookies() async {
    _cookieJar.clear();
    _cookieExpirations.clear();
    await _secureStorage?.delete(key: _cookieStorageKey);
  }

  Map<String, String> get cookies => Map.unmodifiable(_cookieJar);

  void _removeExpiredCookies() {
    final now = DateTime.now();
    final expired = _cookieExpirations.entries
        .where((entry) => !entry.value.isAfter(now))
        .map((entry) => entry.key)
        .toList(growable: false);
    for (final key in expired) {
      _cookieJar.remove(key);
      _cookieExpirations.remove(key);
    }
  }

  Future<void> _persistCookies() async {
    final storage = _secureStorage;
    if (storage == null) return;

    if (_cookieJar.isEmpty) {
      await storage.delete(key: _cookieStorageKey);
      return;
    }

    final encoded = {
      for (final entry in _cookieJar.entries)
        entry.key: {
          'value': entry.value,
          if (_cookieExpirations[entry.key] != null)
            'expiresAt': _cookieExpirations[entry.key]!.toIso8601String(),
        },
    };
    await storage.write(key: _cookieStorageKey, value: jsonEncode(encoded));
  }

  Future<Response<T>> post<T>(String path,
      {dynamic data, Duration? receiveTimeout}) {
    if (receiveTimeout != null) {
      return _dio.post<T>(
        path,
        data: data,
        options: Options(receiveTimeout: receiveTimeout),
      );
    }
    return _dio.post<T>(path, data: data);
  }

  Future<Response<T>> get<T>(String path,
      {Map<String, dynamic>? query, Duration? receiveTimeout}) {
    if (receiveTimeout != null) {
      return _dio.get<T>(
        path,
        queryParameters: query,
        options: Options(receiveTimeout: receiveTimeout),
      );
    }
    return _dio.get<T>(path, queryParameters: query);
  }

  Future<Response<T>> put<T>(String path, {dynamic data}) {
    return _dio.put<T>(path, data: data);
  }

  Future<Response<T>> delete<T>(String path) {
    return _dio.delete<T>(path);
  }
}
