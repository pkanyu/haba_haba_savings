import 'package:flutter/foundation.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/transaction_repository.dart';

/// Provider for transaction state management
class TransactionProvider with ChangeNotifier {
  final TransactionRepository _repository = TransactionRepository();

  // State
  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  String? _error;

  // Stats
  double _totalSaved = 0.0;
  int _transactionCount = 0;
  double _averageRoundup = 0.0;
  int _currentStreak = 0;
  double _thisMonthSaved = 0.0;

  // Getters
  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get totalSaved => _totalSaved;
  int get transactionCount => _transactionCount;
  double get averageRoundup => _averageRoundup;
  int get currentStreak => _currentStreak;
  double get thisMonthSaved => _thisMonthSaved;

  /// Load transactions from Supabase
  Future<void> loadTransactions({required String phoneNumber}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Load transactions
      _transactions = await _repository.getTransactions(phoneNumber);

      // Load stats
      final stats = await _repository.getStats(phoneNumber);
      _totalSaved = stats.totalSaved;
      _transactionCount = stats.transactionCount;
      _averageRoundup = stats.averageRoundup;
      _currentStreak = stats.currentStreak;
      _thisMonthSaved = stats.thisMonthSaved;

      print(
          '📊 Loaded ${_transactions.length} transactions, Total: $_totalSaved');
    } catch (e) {
      print('❌ Error loading transactions: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new transaction (saves to Supabase)
  Future<bool> addTransaction(TransactionModel transaction) async {
    try {
      final created = await _repository.createTransaction(transaction);

      if (created != null) {
        // Add to beginning of list (most recent first)
        _transactions.insert(0, created);

        // Update stats
        _totalSaved += created.amountSaved;
        _transactionCount++;
        _thisMonthSaved += created.amountSaved;

        // Recalculate average
        if (_transactionCount > 0) {
          _averageRoundup = _totalSaved / _transactionCount;
        }

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Error adding transaction: $e');
      return false;
    }
  }

  /// Update transaction status
  Future<bool> updateTransactionStatus(String id, String status) async {
    try {
      await _repository.updateTransactionStatus(id, status);

      // Update local state
      final index = _transactions.indexWhere((t) => t.id == id);
      if (index != -1) {
        _transactions[index] = _transactions[index].copyWith(status: status);
        notifyListeners();
      }

      return true;
    } catch (e) {
      print('❌ Error updating transaction: $e');
      return false;
    }
  }

  /// Subscribe to real-time transaction updates
  void subscribeToRealTimeUpdates() {
    _repository.subscribeToTransactions(
      onInsert: (transaction) {
        print('🔄 Real-time: New transaction received');

        // Check if already exists
        final exists = _transactions.any((t) => t.id == transaction.id);
        if (!exists) {
          _transactions.insert(0, transaction);
          _totalSaved += transaction.amountSaved;
          _transactionCount++;
          notifyListeners();
        }
      },
    );
  }

  /// Unsubscribe from real-time updates
  void unsubscribeFromRealTimeUpdates() {
    _repository.unsubscribeFromTransactions();
  }

  /// Get transactions for a specific period
  List<TransactionModel> getTransactionsForPeriod(
      DateTime start, DateTime end) {
    return _transactions.where((t) {
      return t.createdAt.isAfter(start) && t.createdAt.isBefore(end);
    }).toList();
  }

  /// Get today's transactions
  List<TransactionModel> get todayTransactions {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getTransactionsForPeriod(startOfDay, endOfDay);
  }

  /// Get this week's transactions
  List<TransactionModel> get thisWeekTransactions {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startDate =
        DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    return getTransactionsForPeriod(startDate, now);
  }

  /// Get this month's transactions
  List<TransactionModel> get thisMonthTransactions {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    return getTransactionsForPeriod(startOfMonth, now);
  }

  /// Calculate savings by category (based on AI reason)
  Map<String, double> get savingsByCategory {
    final Map<String, double> categories = {};

    for (final t in _transactions) {
      final reason = t.aiReason?.toLowerCase() ?? 'other';
      String category = 'Other';

      if (reason.contains('uber') ||
          reason.contains('bolt') ||
          reason.contains('matatu')) {
        category = 'Transport';
      } else if (reason.contains('food') ||
          reason.contains('restaurant') ||
          reason.contains('kfc')) {
        category = 'Food';
      } else if (reason.contains('shopping') ||
          reason.contains('naivas') ||
          reason.contains('carrefour')) {
        category = 'Shopping';
      } else if (reason.contains('kplc') ||
          reason.contains('water') ||
          reason.contains('utility')) {
        category = 'Utilities';
      } else if (reason.contains('airtime') || reason.contains('safaricom')) {
        category = 'Airtime';
      }

      categories[category] = (categories[category] ?? 0) + t.amountSaved;
    }

    return categories;
  }

  /// Clear all data (for logout)
  void clear() {
    _transactions = [];
    _totalSaved = 0.0;
    _transactionCount = 0;
    _averageRoundup = 0.0;
    _currentStreak = 0;
    _thisMonthSaved = 0.0;
    _error = null;

    unsubscribeFromRealTimeUpdates();
    notifyListeners();
  }
}
