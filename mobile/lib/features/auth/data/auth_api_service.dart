import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../domain/user.dart';

class AuthApiService {
  final Dio _dio;

  AuthApiService({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  Future<({User user, String token})> register({
    required String username,
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      '/api/v1/auth/register',
      data: {
        'username': username.trim().toLowerCase(),
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );

    final data = response.data as Map<String, dynamic>;
    final token = data['access_token'] as String;
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    return (user: user, token: token);
  }

  Future<({User user, String token})> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      '/api/v1/auth/login',
      data: {
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );

    final data = response.data as Map<String, dynamic>;
    final token = data['access_token'] as String;
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    return (user: user, token: token);
  }

  Future<User> getMe() async {
    final response = await _dio.get('/api/v1/auth/me');
    return User.fromJson(response.data as Map<String, dynamic>);
  }

  /// Ubah username. Password saat ini dipakai sebagai verifikasi.
  Future<User> updateMe({
    required String username,
    required String currentPassword,
  }) async {
    final response = await _dio.patch(
      '/api/v1/auth/me',
      data: {
        'username': username.trim().toLowerCase(),
        'current_password': currentPassword,
      },
    );
    return User.fromJson(response.data as Map<String, dynamic>);
  }

  /// Ubah password setelah verifikasi password saat ini.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _dio.post(
      '/api/v1/auth/change-password',
      data: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }
}
