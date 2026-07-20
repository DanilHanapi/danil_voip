import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static const String _extensionKey = 'sip_extension';
  static const String _passwordKey = 'sip_password';
  static const String _serverKey = 'sip_server';

  static final AuthService _instance = AuthService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  AuthService._();

  static AuthService get instance => _instance;

  /// Simpan kredensial login secara aman
  Future<void> saveCredentials({
    required String extension,
    required String password,
    required String server,
  }) async {
    await Future.wait([
      _storage.write(key: _extensionKey, value: extension),
      _storage.write(key: _passwordKey, value: password),
      _storage.write(key: _serverKey, value: server),
    ]);
  }

  /// Ambil kredensial login yang tersimpan
  Future<Map<String, String>?> getCredentials() async {
    final extension = await _storage.read(key: _extensionKey);
    final password = await _storage.read(key: _passwordKey);
    final server = await _storage.read(key: _serverKey);

    if (extension != null && password != null && server != null) {
      return {'extension': extension, 'password': password, 'server': server};
    }
    return null;
  }

  /// Hapus kredensial (saat logout)
  Future<void> deleteCredentials() async {
    await Future.wait([
      _storage.delete(key: _extensionKey),
      _storage.delete(key: _passwordKey),
      _storage.delete(key: _serverKey),
    ]);
  }

  /// Cek apakah ada kredensial yang tersimpan
  Future<bool> hasCredentials() async {
    final extension = await _storage.read(key: _extensionKey);
    return extension != null;
  }
}
