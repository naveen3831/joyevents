import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';
import '../models/user_model.dart';
import 'api_service.dart';
import 'firebase_notification_service.dart';

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  AuthService._internal();

  final _storage = const FlutterSecureStorage();
  final _apiService = ApiService();

  UserModel? _currentUser;
  bool _isLoading = true;
  bool _isGuest = false;
  bool _hasSeenOnboarding = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;
  bool get isGuest => _isGuest;
  bool get hasSeenOnboarding => _hasSeenOnboarding;

  void completeOnboarding() {
    if (_hasSeenOnboarding) return;
    _hasSeenOnboarding = true;
    notifyListeners();
  }

  void enterGuestMode() {
    _isGuest = true;
    _hasSeenOnboarding = true;
    notifyListeners();
  }

  void exitGuestMode() {
    if (!_isGuest) return;
    _isGuest = false;
    notifyListeners();
  }

  // Initialize and check stored token
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token != null && token.isNotEmpty) {
        final user = await getMe().timeout(const Duration(seconds: 3));
        if (user != null && (user.isCustomer || user.isMerchant)) {
          _currentUser = user;
          _isGuest = false;
          _hasSeenOnboarding = true;
          FirebaseNotificationService().registerTokenWithBackend();
        } else {
          // Unknown/unsupported roles — clear session
          await logout(markOnboardingSeen: false);
        }
      }
    } catch (_) {
      await logout(markOnboardingSeen: false);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Login
  Future<UserModel> login(String email, String password) async {
    try {
      final response = await _apiService.dio.post(
        ApiConfig.login,
        data: {'email': email.trim().toLowerCase(), 'password': password},
      );

      final data = response.data;
      final token = data['token']?.toString();
      final userData = data['user'] ?? data;

      if (token == null || token.isEmpty) {
        throw Exception('Token not received from server');
      }

      final user = UserModel.fromJson(userData);

      if (!user.isCustomer && !user.isMerchant) {
        throw Exception('Access restricted: This app is for customers and merchants only.');
      }

      await _storage.write(key: 'auth_token', value: token);
      await _storage.write(key: 'user_data', value: jsonEncode(user.toJson()));

      _currentUser = user;
      _isGuest = false;
      _hasSeenOnboarding = true;
      notifyListeners();
      FirebaseNotificationService().registerTokenWithBackend();
      return user;
    } catch (e) {
      throw ApiService.parseError(e);
    }
  }

  // Register
  Future<UserModel> register(String name, String email, String password) async {
    try {
      final response = await _apiService.dio.post(
        ApiConfig.register,
        data: {
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
          'role': 'user', // Customer role in backend
        },
      );

      final data = response.data;
      final token = data['token']?.toString();
      final userData = data['user'] ?? data;

      final user = UserModel.fromJson(userData);

      if (token != null && token.isNotEmpty) {
        await _storage.write(key: 'auth_token', value: token);
        await _storage.write(key: 'user_data', value: jsonEncode(user.toJson()));
        _currentUser = user;
        _isGuest = false;
        _hasSeenOnboarding = true;
        notifyListeners();
        FirebaseNotificationService().registerTokenWithBackend();
      }

      return user;
    } catch (e) {
      throw ApiService.parseError(e);
    }
  }

  // Update stored user model
  Future<void> updateUser(UserModel user) async {
    _currentUser = user;
    await _storage.write(key: 'user_data', value: jsonEncode(user.toJson()));
    notifyListeners();
  }

  // Fetch current user details (/api/auth/me)
  Future<UserModel?> getMe() async {
    try {
      final response = await _apiService.dio.get(ApiConfig.me);
      final data = response.data;
      final userData = data['user'] ?? data;
      final user = UserModel.fromJson(userData);
      _currentUser = user;
      await _storage.write(key: 'user_data', value: jsonEncode(user.toJson()));
      notifyListeners();
      return user;
    } catch (_) {
      return null;
    }
  }

  // Update profile
  Future<void> updateProfile(dynamic payload) async {
    try {
      final response = await _apiService.dio.patch(
        ApiConfig.updateProfile,
        data: payload,
      );
      final data = response.data;
      final userData = data['user'] ?? data;
      _currentUser = UserModel.fromJson(userData);
      notifyListeners();
    } catch (e) {
      throw ApiService.parseError(e);
    }
  }

  // Change Password
  Future<void> changePassword(String currentPassword, String newPassword) async {
    try {
      await _apiService.dio.post(
        ApiConfig.changePassword,
        data: {
          'oldPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
    } catch (e) {
      throw ApiService.parseError(e);
    }
  }

  // Request Account Deletion (awaits admin approval before deletion)
  Future<void> deleteAccount(String password, {String reason = ''}) async {
    try {
      await _apiService.dio.post(
        ApiConfig.deleteAccount,
        data: {
          'password': password,
          if (reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
      );
      await getMe();
    } catch (e) {
      throw ApiService.parseError(e);
    }
  }

  // Cancel Pending Account Deletion Request
  Future<void> cancelDeletionRequest() async {
    try {
      await _apiService.dio.post('/auth/cancel-account-deletion');
      await getMe();
    } catch (e) {
      throw ApiService.parseError(e);
    }
  }

  // Forgot Password
  Future<void> forgotPassword(String email) async {
    try {
      await _apiService.dio.post(
        ApiConfig.forgotPassword,
        data: {'email': email.trim().toLowerCase()},
      );
    } catch (e) {
      throw ApiService.parseError(e);
    }
  }

  // Update local wallet balance directly after wallet deposit/booking
  void updateWalletBalance(double newBalance) {
    if (_currentUser != null) {
      _currentUser = UserModel(
        id: _currentUser!.id,
        name: _currentUser!.name,
        email: _currentUser!.email,
        role: _currentUser!.role,
        phone: _currentUser!.phone,
        walletBalance: newBalance,
        createdAt: _currentUser!.createdAt,
      );
      notifyListeners();
    }
  }

  // Logout
  Future<void> logout({bool markOnboardingSeen = true}) async {
    if (kDebugMode) {
      debugPrint('[LOGOUT] Starting logout teardown...');
    }

    // 1. Attempt backend device token unregistration (fail-safe)
    try {
      await FirebaseNotificationService().unregisterTokenFromBackend();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[LOGOUT WARNING] Unregistering token failed: $e');
      }
    }

    // 2. Clear locally stored secure credentials
    try {
      await _storage.delete(key: 'auth_token');
      await _storage.delete(key: 'user_data');
      if (kDebugMode) {
        debugPrint('[LOGOUT] Tokens and user data cleared from secure storage.');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[LOGOUT WARNING] Error deleting storage keys: $e');
      }
    }

    // 3. Reset authenticated user state and notify router listeners
    _currentUser = null;
    _isGuest = false;
    if (markOnboardingSeen) {
      _hasSeenOnboarding = true;
    }
    notifyListeners();

    if (kDebugMode) {
      debugPrint('[LOGOUT] User state cleared & listeners notified. Router redirecting to /login.');
    }
  }
}


