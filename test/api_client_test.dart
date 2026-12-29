import 'dart:typed_data';

import 'package:carlton_leisure_app/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('persists and restores authentication cookies securely', () async {
    final storage = _MemorySecureStorage();
    final client = ApiClient(secureStorage: storage);
    final adapter = _SessionAdapter();
    client.dio.httpClientAdapter = adapter;

    await client.post<dynamic>('/Auth/login');
    expect(storage.values['api_session_cookies'], isNotNull);

    final restoredClient = ApiClient(secureStorage: storage);
    final restoredAdapter = _SessionAdapter();
    restoredClient.dio.httpClientAdapter = restoredAdapter;
    await restoredClient.restoreCookies();
    await restoredClient.get<dynamic>('/profile');

    expect(restoredAdapter.cookieHeader, contains('auth_token=access-value'));
    expect(
        restoredAdapter.cookieHeader, contains('refresh_token=refresh-value'));
  });
}

class _SessionAdapter implements HttpClientAdapter {
  String? cookieHeader;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    cookieHeader = options.headers['Cookie'] as String?;
    final headers = <String, List<String>>{
      Headers.contentTypeHeader: ['application/json'],
    };
    if (options.uri.path.endsWith('/Auth/login')) {
      headers['set-cookie'] = [
        'auth_token=access-value; Path=/; Expires=Wed, 01 Jan 2031 00:00:00 GMT',
        'refresh_token=refresh-value; Path=/; Expires=Wed, 08 Jan 2031 00:00:00 GMT',
      ];
    }
    return ResponseBody.fromString('{}', 200, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

class _MemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values.remove(key);
  }
}
