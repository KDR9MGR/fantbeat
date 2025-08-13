import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Store user authentication state
  static Future<void> saveUserToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_token', token);
  }

  static Future<void> saveUserProfile(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_profile', jsonEncode(userData));
  }

  static Future<String?> getUserToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_token');
  }

  static Future<Map<String, dynamic>?> getUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final profileStr = prefs.getString('user_profile');
    if (profileStr != null) {
      return jsonDecode(profileStr) as Map<String, dynamic>;
    }
    return null;
  }

  static Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_token');
    await prefs.remove('user_profile');
  }

  // Login functionality - using Supabase authentication
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        final userData = {
          'id': response.user!.id,
          'email': response.user!.email,
          'token': response.session?.accessToken ?? '',
          'name': response.user!.userMetadata?['name'] ?? '',
          'role': 'user', // Default role
        };

        await saveUserToken(userData['token']);
        await saveUserProfile(userData);

        return userData;
      } else {
        throw Exception('Login failed: Invalid credentials');
      }
    } catch (e) {
      throw Exception('Login failed: ${e.toString()}');
    }
  }

  // Admin login functionality
  static Future<Map<String, dynamic>> adminLogin(
      String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        // Check if user is admin (for now, check against predefined admin emails)
        final isAdmin = _isAdminEmail(email);
        
        if (!isAdmin) {
          await _supabase.auth.signOut();
          throw Exception('Access denied: Admin privileges required');
        }

        final userData = {
          'id': response.user!.id,
          'email': response.user!.email,
          'token': response.session?.accessToken ?? '',
          'name': response.user!.userMetadata?['name'] ?? 'Admin',
          'role': 'admin',
        };

        await saveUserToken(userData['token']);
        await saveUserProfile(userData);

        return userData;
      } else {
        throw Exception('Admin login failed: Invalid credentials');
      }
    } catch (e) {
      throw Exception('Admin login failed: ${e.toString()}');
    }
  }

  // Check if email is in admin list
  static bool _isAdminEmail(String email) {
    final adminEmails = [
      'admin@fantabet.com',
      'administrator@fantabet.com',
      'support@fantabet.com',
      // Add more admin emails as needed
    ];
    return adminEmails.contains(email.toLowerCase());
  }

  // Check if current user is admin
  static Future<bool> isAdmin() async {
    final userData = await getUserProfile();
    return userData != null && userData['role'] == 'admin';
  }

  // Get user role
  static Future<String> getUserRole() async {
    final userData = await getUserProfile();
    return userData?['role'] ?? 'user';
  }

  // Registration functionality - using Supabase authentication
  static Future<Map<String, dynamic>> register(
      String name, String email, String password) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );

      if (response.user != null) {
        // Save registration success to cache
        await _saveRegistrationToCache(name, email);
        return {
          'status': 'success',
          'message': 'Registration successful. Please check your email for verification.',
          'user': {
            'id': response.user!.id,
            'email': response.user!.email,
            'name': name,
          }
        };
      } else {
        throw Exception('Registration failed: Unable to create account');
      }
    } catch (e) {
      throw Exception('Registration failed: ${e.toString()}');
    }
  }

  // Save registration info to cache using SharedPreferences
  static Future<void> _saveRegistrationToCache(
      String name, String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save registration data
      await prefs.setString('last_registration_name', name);
      await prefs.setString('last_registration_email', email);
      await prefs.setString(
          'last_registration_date', DateTime.now().toIso8601String());

      // You might want to save a flag indicating successful registration
      await prefs.setBool('registration_completed', true);
    } catch (e) {
      print('Cache save error: ${e.toString()}');
      // We don't throw here since this is an auxiliary operation
    }
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final session = _supabase.auth.currentSession;
    return session != null && session.user != null;
  }

  // Logout functionality
  static Future<void> logout() async {
    await _supabase.auth.signOut();
    await clearUserData();
  }

  // Clear registration cache (useful after login)
  static Future<void> clearRegistrationCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('last_registration_name');
      await prefs.remove('last_registration_email');
      await prefs.remove('last_registration_date');
      await prefs.remove('registration_completed');
    } catch (e) {
      print('Cache clear error: ${e.toString()}');
    }
  }
}
