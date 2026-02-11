import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/transaction_model.dart';

/// Repository for transaction data operations
class TransactionRepository {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _subscription;

  /// Get transactions for a user
  Future<List<TransactionModel>> getTransactions(
    String phoneNumber, {
    int limit = 50,
  }) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('phone_number', phoneNumber)
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map((json) => TransactionModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error fetching transactions: $e');
      return [];
    }
  }

  /// Create a new transaction
  Future<TransactionModel?> createTransaction(
      TransactionModel transaction) async {
    try {
      final data = transaction.toJson();

      // Remove empty id - Supabase will generate it
      if (data['id'] == null || data['id'] == '') {
        data.remove('id');
      }

      final response =
          await _supabase.from('transactions').insert(data).select().single();

      return TransactionModel.fromJson(response);
    } catch (e) {
      print('❌ Error creating transaction: $e');
      rethrow;
    }
  }

  /// Update transaction status
  Future<void> updateTransactionStatus(String id, String status) async {
    try {
      await _supabase
          .from('transactions')
          .update({'status': status}).eq('id', id);
    } catch (e) {
      print('❌ Error updating transaction status: $e');
      rethrow;
    }
  }

  /// Get transaction stats for a user
  Future<TransactionStats> getStats(String phoneNumber) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('phone_number', phoneNumber)
          .eq('status', 'completed');

      final transactions = (response as List)
          .map((json) => TransactionModel.fromJson(json))
          .toList();

      // Calculate stats
      double totalSaved = 0;
      double thisMonthSaved = 0;
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);

      for (final t in transactions) {
        totalSaved += t.amountSaved;
        if (t.createdAt.isAfter(startOfMonth)) {
          thisMonthSaved += t.amountSaved;
        }
      }

      final averageRoundup =
          transactions.isNotEmpty ? totalSaved / transactions.length : 0.0;

      // Calculate streak
      int currentStreak = _calculateStreak(transactions);

      return TransactionStats(
        totalSaved: totalSaved,
        transactionCount: transactions.length,
        averageRoundup: averageRoundup,
        currentStreak: currentStreak,
        thisMonthSaved: thisMonthSaved,
      );
    } catch (e) {
      print('❌ Error fetching stats: $e');
      return TransactionStats.empty();
    }
  }

  /// Calculate consecutive days with transactions
  int _calculateStreak(List<TransactionModel> transactions) {
    if (transactions.isEmpty) return 0;

    // Sort by date descending
    final sorted = List<TransactionModel>.from(transactions)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    int streak = 0;
    DateTime? lastDate;

    for (final t in sorted) {
      final txDate = DateTime(
        t.createdAt.year,
        t.createdAt.month,
        t.createdAt.day,
      );

      if (lastDate == null) {
        // First transaction
        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);
        final diff = todayDate.difference(txDate).inDays;

        if (diff > 1) {
          // More than 1 day gap from today - no streak
          break;
        }
        streak = 1;
        lastDate = txDate;
      } else {
        final diff = lastDate.difference(txDate).inDays;

        if (diff == 0) {
          // Same day, continue
          continue;
        } else if (diff == 1) {
          // Consecutive day
          streak++;
          lastDate = txDate;
        } else {
          // Gap in streak
          break;
        }
      }

      // Cap at 365 days
      if (streak >= 365) break;
    }

    return streak;
  }

  /// Subscribe to real-time transaction updates
  void subscribeToTransactions({
    required Function(TransactionModel) onInsert,
  }) {
    _subscription?.unsubscribe();

    _subscription = _supabase
        .channel('transactions_changes')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'transactions',
          callback: (payload) {
            print('🔄 Real-time insert: ${payload.newRecord}');
            try {
              final transaction = TransactionModel.fromJson(payload.newRecord);
              onInsert(transaction);
            } catch (e) {
              print('❌ Error parsing real-time transaction: $e');
            }
          },
        )
        .subscribe();

    print('📡 Subscribed to real-time transaction updates');
  }

  /// Unsubscribe from real-time updates
  void unsubscribeFromTransactions() {
    _subscription?.unsubscribe();
    _subscription = null;
    print('📡 Unsubscribed from real-time updates');
  }

  /// Get total saved amount
  Future<double> getTotalSaved(String phoneNumber) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select('amount_saved')
          .eq('phone_number', phoneNumber)
          .eq('status', 'completed');

      double total = 0;
      for (final row in response as List) {
        total += (row['amount_saved'] as num?)?.toDouble() ?? 0;
      }

      return total;
    } catch (e) {
      print('❌ Error fetching total saved: $e');
      return 0;
    }
  }

  /// Check if transaction with M-Pesa code exists
  Future<bool> transactionExists(String mpesaCode) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select('id')
          .eq('mpesa_transaction_id', mpesaCode)
          .maybeSingle();

      return response != null;
    } catch (e) {
      print('❌ Error checking transaction existence: $e');
      return false;
    }
  }
}

/// Transaction statistics model
class TransactionStats {
  final double totalSaved;
  final int transactionCount;
  final double averageRoundup;
  final int currentStreak;
  final double thisMonthSaved;

  TransactionStats({
    required this.totalSaved,
    required this.transactionCount,
    required this.averageRoundup,
    required this.currentStreak,
    required this.thisMonthSaved,
  });

  factory TransactionStats.empty() => TransactionStats(
        totalSaved: 0,
        transactionCount: 0,
        averageRoundup: 0,
        currentStreak: 0,
        thisMonthSaved: 0,
      );
}
