import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'journey_preference_service.dart';

enum SessionStatus {
  active,
  expired,
  unauthenticated,
}

/// Service managing persistent user authentication sessions across cold starts,
/// offline periods, and standalone usage (with or without USB debugging).
/// Sessions remain active until the user explicitly clicks Logout.
class SessionService {
  static final SessionService _instance = SessionService._internal();
  factory SessionService() => _instance;
  SessionService._internal();

  static const String _keyLoginTime = 'ethio_session_login_time';
  static const String _keyLastActive = 'ethio_session_last_active';
  static const String _keyUid = 'ethio_session_uid';
  static const String _keyRole = 'ethio_session_role';
  static const String _keyLoggedOut = 'ethio_session_explicit_logout';

  /// Call whenever a user successfully logs in or registers.
  Future<void> recordLogin(String uid, {String? role}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    await prefs.setInt(_keyLoginTime, now);
    await prefs.setInt(_keyLastActive, now);
    await prefs.setString(_keyUid, uid);
    await prefs.setBool(_keyLoggedOut, false);
    if (role != null && role.isNotEmpty) {
      await prefs.setString(_keyRole, role);
    }
  }

  /// Caches resolved Firestore role locally for standalone/offline resume.
  Future<void> cacheUserRole(String role) async {
    if (role.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyRole, role);
    } catch (_) {}
  }

  Future<String?> getCachedUserRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyRole);
    } catch (_) {
      return null;
    }
  }

  /// Update the last activity timestamp to keep active session metadata fresh.
  Future<void> touchActivity() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastActive, DateTime.now().millisecondsSinceEpoch);
  }

  /// Checks whether the user currently has a valid persistent session.
  /// Waits for Firebase Auth hydration on cold start and never expires silently.
  Future<SessionStatus> checkSessionStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final explicitlyLoggedOut = prefs.getBool(_keyLoggedOut) ?? false;
    if (explicitlyLoggedOut) {
      return SessionStatus.unauthenticated;
    }

    final user = await AuthService().waitForCurrentUser();
    if (user == null) {
      return SessionStatus.unauthenticated;
    }

    final lastActive = prefs.getInt(_keyLastActive);
    if (lastActive == null || prefs.getString(_keyUid) != user.uid) {
      await recordLogin(user.uid);
    } else {
      await touchActivity();
    }

    await JourneyPreferenceService.instance.initialize();
    return SessionStatus.active;
  }

  /// Unified logout method for the entire application.
  /// Only invoked when the user explicitly clicks a Logout button.
  Future<void> logout(BuildContext context, {String? reason}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedOut, true);
    await prefs.remove(_keyLoginTime);
    await prefs.remove(_keyLastActive);
    await prefs.remove(_keyUid);
    await prefs.remove(_keyRole);

    await JourneyPreferenceService.instance.clear();
    await AuthService().signOut();

    if (!context.mounted) return;

    // Reset navigation stack to root welcome screen
    Navigator.of(context).pushNamedAndRemoveUntil('/welcome', (route) => false);

    if (reason != null && reason.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(reason),
          backgroundColor: const Color(0xFF5E4534), // EthioColors.earth
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}
