import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';

class SupabaseService {
  final SupabaseClient _client = SupabaseConfig.client;

  /// Fetch all transactions for a user
  Future<List<TransactionModel>> getTransactions({
    String? phoneNumber,
    int limit = 50,
  }) async {
    try {
      final response = phoneNumber != null
          ? await _client
              .from('transactions')
              .select()
              .eq('phone_number', phoneNumber)
              .order('created_at', ascending: false)
              .limit(limit)
          : await _client
              .from('transactions')
              .select()
              .order('created_at', ascending: false)
              .limit(limit);

      return (response as List)
          .map((json) => TransactionModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Supabase Error (getTransactions): $e');
      return [];
    }
  }

  /// Insert a new transaction (handles duplicates gracefully)
  Future<TransactionModel?> createTransaction(
      TransactionModel transaction) async {
    try {
      // FIRST: Check if transaction with this M-Pesa code already exists
      if (transaction.mpesaTransactionId != null &&
          transaction.mpesaTransactionId!.isNotEmpty) {
        print(
            '🔍 Checking for existing transaction: ${transaction.mpesaTransactionId}');

        final existingList = await _client
            .from('transactions')
            .select()
            .eq('mpesa_transaction_id', transaction.mpesaTransactionId!);

        if (existingList != null && (existingList as List).isNotEmpty) {
          print(
              '⚠️ Transaction ${transaction.mpesaTransactionId} already exists, returning existing');
          return TransactionModel.fromJson(existingList.first);
        }
      }

      // No duplicate found, insert new transaction
      print('💾 Inserting new transaction...');
      final response = await _client
          .from('transactions')
          .insert(transaction.toJson())
          .select()
          .single();

      print('✅ Transaction saved to Supabase successfully');
      return TransactionModel.fromJson(response);
    } catch (e) {
      // Handle duplicate key error gracefully
      if (e.toString().contains('duplicate key') ||
          e.toString().contains('23505')) {
        print('⚠️ Duplicate detected in catch, trying to fetch existing...');

        // Try to return the existing record
        try {
          if (transaction.mpesaTransactionId != null) {
            final existing = await _client
                .from('transactions')
                .select()
                .eq('mpesa_transaction_id', transaction.mpesaTransactionId!)
                .maybeSingle();

            if (existing != null) {
              print('✅ Found existing transaction, returning it');
              return TransactionModel.fromJson(existing);
            }
          }
        } catch (_) {}
      }

      print('❌ Supabase Error (createTransaction): $e');
      return null;
    }
  }

  /// Update transaction status
  Future<bool> updateTransactionStatus(String id, String status) async {
    try {
      await _client
          .from('transactions')
          .update({'status': status}).eq('id', id);
      return true;
    } catch (e) {
      print('❌ Supabase Error (updateStatus): $e');
      return false;
    }
  }

  /// Update transaction by M-Pesa code
  Future<bool> updateTransactionByMpesaCode(
      String mpesaCode, Map<String, dynamic> updates) async {
    try {
      await _client
          .from('transactions')
          .update(updates)
          .eq('mpesa_transaction_id', mpesaCode);
      return true;
    } catch (e) {
      print('❌ Supabase Error (updateByMpesaCode): $e');
      return false;
    }
  }

  /// Get user by phone number
  Future<UserModel?> getUserByPhone(String phoneNumber) async {
    try {
      final response = await _client
          .from('users')
          .select()
          .eq('phone_number', phoneNumber)
          .maybeSingle();

      if (response == null) return null;
      return UserModel.fromJson(response);
    } catch (e) {
      print('❌ Supabase Error (getUserByPhone): $e');
      return null;
    }
  }

  /// Create or get user
  Future<UserModel?> getOrCreateUser({
    required String phoneNumber,
    String? name,
  }) async {
    try {
      // Try to get existing user
      var user = await getUserByPhone(phoneNumber);
      if (user != null) return user;

      // Create new user
      final response = await _client
          .from('users')
          .insert({
            'phone_number': phoneNumber,
            'name': name,
            'total_saved': 0,
          })
          .select()
          .single();

      return UserModel.fromJson(response);
    } catch (e) {
      print('❌ Supabase Error (getOrCreateUser): $e');
      return null;
    }
  }

  /// Update user total saved
  Future<bool> updateUserTotalSaved(String visibleId, double amount) async {
    try {
      await _client.from('users').update({
        'total_saved': amount,
      }).eq('id', visibleId);
      return true;
    } catch (e) {
      print('❌ Supabase Error (updateTotalSaved): $e');
      return false;
    }
  }

  /// Get transaction by M-Pesa code
  Future<TransactionModel?> getTransactionByMpesaCode(String mpesaCode) async {
    try {
      final response = await _client
          .from('transactions')
          .select()
          .eq('mpesa_transaction_id', mpesaCode)
          .maybeSingle();

      if (response == null) return null;
      return TransactionModel.fromJson(response);
    } catch (e) {
      print('❌ Supabase Error (getByMpesaCode): $e');
      return null;
    }
  }

  /// Check if transaction exists
  Future<bool> transactionExists(String mpesaCode) async {
    try {
      final response = await _client
          .from('transactions')
          .select('id')
          .eq('mpesa_transaction_id', mpesaCode)
          .maybeSingle();

      return response != null;
    } catch (e) {
      print('❌ Supabase Error (transactionExists): $e');
      return false;
    }
  }

  /// Get total saved for a user
  Future<double> getTotalSaved(String phoneNumber) async {
    try {
      final response = await _client
          .from('transactions')
          .select('amount_saved')
          .eq('phone_number', phoneNumber)
          .eq('status', 'completed');

      double total = 0;
      for (var row in (response as List)) {
        total += (row['amount_saved'] as num?)?.toDouble() ?? 0;
      }
      return total;
    } catch (e) {
      print('❌ Supabase Error (getTotalSaved): $e');
      return 0;
    }
  }
}
