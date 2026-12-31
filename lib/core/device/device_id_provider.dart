import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class DeviceIdProvider {
  Future<String> getDeviceId();
}

class PersistentDeviceIdProvider implements DeviceIdProvider {
  PersistentDeviceIdProvider(this._secureStorage);

  static const String _storageKey = 'carlton_mobile_device_id_v1';
  final FlutterSecureStorage _secureStorage;
  String? _deviceId;
  Future<String>? _pendingLoad;

  @override
  Future<String> getDeviceId() {
    final cached = _deviceId;
    if (cached != null) return Future.value(cached);
    return _pendingLoad ??= _loadOrCreateDeviceId();
  }

  Future<String> _loadOrCreateDeviceId() async {
    try {
      final stored = await _secureStorage.read(key: _storageKey);
      if (stored != null && stored.isNotEmpty) {
        _deviceId = stored;
        return stored;
      }

      final created = _createDeviceId();
      await _secureStorage.write(key: _storageKey, value: created);
      _deviceId = created;
      return created;
    } finally {
      _pendingLoad = null;
    }
  }

  String _createDeviceId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return 'mobile-${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
