import 'package:flutter/foundation.dart';
import '../data/services/auth_service.dart';

/// Provider for user state management
class UserProvider with ChangeNotifier {
  // User data
  String? _userId;
  String? _phoneNumber;
  String? _name;
  String? _email;
  double _totalSaved = 0.0;
  double _savingsGoal = 5000.0;
  String _aiAggression = 'balanced';
  bool _isAuthenticated = false;

  // Getters
  String? get userId => _userId;
  String? get phoneNumber => _phoneNumber;
  String? get name => _name;
  String? get email => _email;
  double get totalSaved => _totalSaved;
  double get savingsGoal => _savingsGoal;
  String get aiAggression => _aiAggression;
  bool get isAuthenticated => _isAuthenticated;

  /// Get first name for display
  String get firstName => name?.split(' ').first ?? 'Friend';

  /// Get formatted phone number (+254 XXX XXX XXX)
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

  /// Set user from UserProfile
  void setUserFromProfile(UserProfile profile) {
    _userId = profile.id;
    _phoneNumber = profile.phoneNumber;
    _name = profile.fullName;
    _email = profile.email;
    _totalSaved = profile.totalSaved;
    _savingsGoal = profile.savingsGoal;
    _aiAggression = profile.aiAggression;
    _isAuthenticated = true;

    print('👤 UserProvider: User set - $_name ($_phoneNumber)');
    notifyListeners();
  }

  /// Set user manually (for backwards compatibility)
  void setUser({
    required String id,
    required String phoneNumber,
    String? name,
    String? email,
    double totalSaved = 0.0,
  }) {
    _userId = id;
    _phoneNumber = phoneNumber;
    _name = name;
    _email = email;
    _totalSaved = totalSaved;
    _isAuthenticated = true;

    notifyListeners();
  }

  /// Update total saved amount
  void updateTotalSaved(double amount) {
    _totalSaved = amount;
    notifyListeners();
  }

  /// Add to total saved
  void addToTotalSaved(double amount) {
    _totalSaved += amount;
    notifyListeners();
  }

  /// Update savings goal
  void updateSavingsGoal(double goal) {
    _savingsGoal = goal;
    notifyListeners();
  }

  /// Update AI aggression setting
  void updateAiAggression(String aggression) {
    if (['conservative', 'balanced', 'aggressive'].contains(aggression)) {
      _aiAggression = aggression;
      notifyListeners();
    }
  }

  /// Calculate goal progress percentage
  double get goalProgress {
    if (_savingsGoal <= 0) return 0.0;
    return (_totalSaved / _savingsGoal).clamp(0.0, 1.0);
  }

  /// Calculate amount remaining to goal
  double get amountToGoal {
    final remaining = _savingsGoal - _totalSaved;
    return remaining > 0 ? remaining : 0;
  }

  /// Check if goal is reached
  bool get isGoalReached => _totalSaved >= _savingsGoal;

  /// Logout - clear all user data
  void logout() {
    _userId = null;
    _phoneNumber = null;
    _name = null;
    _email = null;
    _totalSaved = 0.0;
    _savingsGoal = 5000.0;
    _aiAggression = 'balanced';
    _isAuthenticated = false;

    print('👤 UserProvider: User logged out');
    notifyListeners();
  }

  /// Refresh user data from AuthService
  Future<void> refreshFromAuth() async {
    final profile = await AuthService.instance.getUserProfile();
    if (profile != null) {
      setUserFromProfile(profile);
    }
  }
}
