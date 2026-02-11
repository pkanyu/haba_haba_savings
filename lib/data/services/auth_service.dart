import 'package:supabase_flutter/supabase_flutter.dart';

/// Authentication service using Supabase Auth
/// Handles sign up, sign in, sign out, and user profile management
class AuthService {
  // Singleton pattern
  static final AuthService _instance = AuthService._internal();
  static AuthService get instance => _instance;
  AuthService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get current authenticated user
  User? get currentUser => _supabase.auth.currentUser;

  /// Check if user is authenticated
  bool get isAuthenticated => currentUser != null;

  /// Get current user's ID
  String? get userId => currentUser?.id;

  /// Stream of auth state changes
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Sign up with email, password, full name, and phone
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
  }) async {
    try {
      // 1. Create auth user
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'phone_number': _formatPhoneNumber(phoneNumber),
        },
      );

      if (response.user == null) {
        throw Exception('Sign up failed - no user returned');
      }

      // 2. Create profile in profiles table
      await _createUserProfile(
        userId: response.user!.id,
        email: email,
        fullName: fullName,
        phoneNumber: phoneNumber,
      );

      // 3. Create entry in users table (for transactions)
      await _createUserRecord(
        userId: response.user!.id,
        fullName: fullName,
        phoneNumber: phoneNumber,
      );

      print('✅ Sign up successful for: $email');
      return true;
    } on AuthException catch (e) {
      print('❌ Auth error during sign up: ${e.message}');
      throw Exception(_getReadableError(e.message));
    } catch (e) {
      print('❌ Error during sign up: $e');
      throw Exception('Failed to create account. Please try again.');
    }
  }

  /// Sign in with email and password
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Sign in failed - invalid credentials');
      }

      print('✅ Sign in successful for: $email');
      return true;
    } on AuthException catch (e) {
      print('❌ Auth error during sign in: ${e.message}');
      throw Exception(_getReadableError(e.message));
    } catch (e) {
      print('❌ Error during sign in: $e');
      throw Exception('Failed to sign in. Please check your credentials.');
    }
  }

  /// Sign out current user
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
      print('✅ Sign out successful');
    } catch (e) {
      print('❌ Error during sign out: $e');
      throw Exception('Failed to sign out. Please try again.');
    }
  }

  /// Get current user's profile from database
  Future<UserProfile?> getUserProfile() async {
    if (!isAuthenticated) return null;

    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId!)
          .maybeSingle();

      if (response == null) {
        // Try users table as fallback
        final userResponse = await _supabase
            .from('users')
            .select()
            .eq('id', userId!)
            .maybeSingle();

        if (userResponse != null) {
          return UserProfile.fromUsersTable(userResponse);
        }
        return null;
      }

      return UserProfile.fromJson(response);
    } catch (e) {
      print('❌ Error fetching user profile: $e');
      return null;
    }
  }

  /// Get user's phone number (formatted for M-Pesa matching)
  Future<String?> getUserPhoneNumber() async {
    final profile = await getUserProfile();
    if (profile?.phoneNumber != null) {
      return _formatPhoneNumber(profile!.phoneNumber!);
    }
    return null;
  }

  /// Update user profile
  Future<bool> updateProfile({
    String? fullName,
    String? phoneNumber,
    double? savingsGoal,
    String? aiAggression,
  }) async {
    if (!isAuthenticated) return false;

    try {
      final updates = <String, dynamic>{};
      if (fullName != null) updates['full_name'] = fullName;
      if (phoneNumber != null)
        updates['phone_number'] = _formatPhoneNumber(phoneNumber);
      if (savingsGoal != null) updates['savings_goal'] = savingsGoal;
      if (aiAggression != null) updates['ai_aggression'] = aiAggression;

      if (updates.isNotEmpty) {
        await _supabase.from('profiles').update(updates).eq('id', userId!);
      }

      return true;
    } catch (e) {
      print('❌ Error updating profile: $e');
      return false;
    }
  }

  /// Send password reset email
  Future<bool> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
      return true;
    } catch (e) {
      print('❌ Error sending password reset: $e');
      throw Exception('Failed to send password reset email.');
    }
  }

  // ============ Private Helper Methods ============

  /// Create user profile in profiles table
  Future<void> _createUserProfile({
    required String userId,
    required String email,
    required String fullName,
    required String phoneNumber,
  }) async {
    try {
      await _supabase.from('profiles').upsert({
        'id': userId,
        'phone_number': _formatPhoneNumber(phoneNumber),
        'full_name': fullName,
        'savings_goal': 5000, // Default goal
        'ai_aggression': 'balanced',
        'notifications_enabled': true,
      });
    } catch (e) {
      print('⚠️ Error creating profile (may already exist): $e');
      // Don't throw - profile might be created by trigger
    }
  }

  /// Create user record in users table (for transaction foreign key)
  Future<void> _createUserRecord({
    required String userId,
    required String fullName,
    required String phoneNumber,
  }) async {
    try {
      await _supabase.from('users').upsert({
        'id': userId,
        'phone_number': _formatPhoneNumber(phoneNumber),
        'name': fullName,
        'total_saved': 0,
      });
    } catch (e) {
      print('⚠️ Error creating user record: $e');
      // Don't throw - might already exist
    }
  }

  /// Format phone number to standard format (254XXXXXXXXX)
  String _formatPhoneNumber(String phone) {
    // Remove all non-digits
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');

    // Handle different formats
    if (cleaned.startsWith('0') && cleaned.length == 10) {
      // 0712345678 → 254712345678
      cleaned = '254${cleaned.substring(1)}';
    } else if (cleaned.startsWith('7') && cleaned.length == 9) {
      // 712345678 → 254712345678
      cleaned = '254$cleaned';
    } else if (cleaned.startsWith('254') && cleaned.length == 12) {
      // Already correct format
    } else if (cleaned.startsWith('+254')) {
      cleaned = cleaned.substring(1); // Remove +
    }

    return cleaned;
  }

  /// Convert Supabase auth errors to readable messages
  String _getReadableError(String message) {
    if (message.contains('Invalid login credentials')) {
      return 'Invalid email or password. Please try again.';
    }
    if (message.contains('Email not confirmed')) {
      return 'Please verify your email address before signing in.';
    }
    if (message.contains('User already registered')) {
      return 'An account with this email already exists.';
    }
    if (message.contains('Password should be at least')) {
      return 'Password must be at least 6 characters long.';
    }
    if (message.contains('rate limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    return message;
  }
}

/// User profile model
class UserProfile {
  final String id;
  final String? phoneNumber;
  final String? fullName;
  final String? avatarUrl;
  final double savingsGoal;
  final String aiAggression;
  final bool notificationsEnabled;
  final DateTime? createdAt;
  final double totalSaved;

  UserProfile({
    required this.id,
    this.phoneNumber,
    this.fullName,
    this.avatarUrl,
    this.savingsGoal = 5000,
    this.aiAggression = 'balanced',
    this.notificationsEnabled = true,
    this.createdAt,
    this.totalSaved = 0,
  });

  /// Create from profiles table response
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      phoneNumber: json['phone_number'] as String?,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      savingsGoal: (json['savings_goal'] as num?)?.toDouble() ?? 5000,
      aiAggression: json['ai_aggression'] as String? ?? 'balanced',
      notificationsEnabled: json['notifications_enabled'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Create from users table response (fallback)
  factory UserProfile.fromUsersTable(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      phoneNumber: json['phone_number'] as String?,
      fullName: json['name'] as String?,
      totalSaved: (json['total_saved'] as num?)?.toDouble() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Get email from current auth user (not stored in profile)
  String? get email => AuthService.instance.currentUser?.email;

  /// Get formatted phone for display (+254 XXX XXX XXX)
  String get formattedPhone {
    if (phoneNumber == null || phoneNumber!.length < 9) return '';
    final phone = phoneNumber!;
    if (phone.length == 12 && phone.startsWith('254')) {
      return '+$phone'.replaceAllMapped(
        RegExp(r'(\+254)(\d{3})(\d{3})(\d{3})'),
        (m) => '${m[1]} ${m[2]} ${m[3]} ${m[4]}',
      );
    }
    return phone;
  }
}
