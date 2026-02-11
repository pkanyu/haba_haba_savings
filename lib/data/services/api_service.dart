import 'dart:convert';
import 'package:http/http.dart' as http;

/// API Service for communicating with backend
/// Handles Paystack payments, AI roundup analysis, and other backend calls
class ApiService {
  // TODO: Update this to your Vercel deployment URL
  static const String _baseUrl = 'https://haba-haba-backend.vercel.app/api';

  // For local development, use:
  // static const String _baseUrl = 'http://localhost:3000/api';

  /// Timeout for API requests
  static const Duration _timeout = Duration(seconds: 30);

  /// Initialize a Paystack payment
  /// Returns authorization URL and reference
  Future<Map<String, dynamic>> initializePayment({
    required double amount,
    required String email,
    required String phoneNumber,
    Map<String, dynamic>? metadata,
  }) async {
    print('📡 API: Initializing payment...');

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/paystack/initialize'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'amount': amount,
              'email': email,
              'phoneNumber': phoneNumber,
              'metadata': metadata,
            }),
          )
          .timeout(_timeout);

      print('📡 API Response: ${response.statusCode}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        throw Exception(data['error'] ??
            data['message'] ??
            'Payment initialization failed');
      }
    } catch (e) {
      print('❌ API Error: $e');
      rethrow;
    }
  }

  /// Verify a Paystack payment
  /// Called when user returns to app after payment
  Future<Map<String, dynamic>> verifyPayment(String reference) async {
    print('📡 API: Verifying payment $reference...');

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/paystack/verify?reference=$reference'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(_timeout);

      print('📡 API Response: ${response.statusCode}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        throw Exception(
            data['error'] ?? data['message'] ?? 'Payment verification failed');
      }
    } catch (e) {
      print('❌ API Error: $e');
      rethrow;
    }
  }

  /// Get AI-powered roundup recommendation
  /// Analyzes transaction and suggests optimal roundup amount
  /// Uses your existing analyze-roundup.js (Groq AI)
  Future<Map<String, dynamic>> analyzeRoundup({
    required double amount,
    List<Map<String, dynamic>>? transactionHistory,
  }) async {
    print('📡 API: Getting AI roundup for KES $amount...');

    try {
      final response = await http
          .post(
            // Your existing Groq AI endpoint
            Uri.parse('$_baseUrl/analyze-roundup'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'amount': amount,
              'transactionHistory': transactionHistory ?? [],
            }),
          )
          .timeout(_timeout);

      print('📡 API Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'roundTo': (data['roundTo'] as num?)?.toDouble() ??
              _fallbackRoundup(amount)['roundTo'],
          'reason': data['reason'] ?? 'Smart roundup',
          'saved': (data['saved'] as num?)?.toDouble() ?? 0,
        };
      } else {
        // Return fallback if AI endpoint fails
        print('⚠️ AI endpoint failed, using fallback');
        return _fallbackRoundup(amount);
      }
    } catch (e) {
      print('⚠️ AI Error: $e - using fallback');
      return _fallbackRoundup(amount);
    }
  }

  /// Fallback roundup calculation when AI is unavailable
  Map<String, dynamic> _fallbackRoundup(double amount) {
    double roundTo;
    String reason;

    if (amount < 100) {
      roundTo = (amount / 10).ceil() * 10;
      reason = 'Rounded to nearest 10';
    } else if (amount < 500) {
      roundTo = (amount / 50).ceil() * 50;
      reason = 'Rounded to nearest 50';
    } else {
      roundTo = (amount / 100).ceil() * 100;
      final saved = roundTo - amount;
      if (saved > 100) {
        roundTo = amount + 100; // Cap at 100 KES savings
        reason = 'Capped at KES 100 savings';
      } else {
        reason = 'Rounded to nearest 100';
      }
    }

    return {
      'roundTo': roundTo,
      'reason': reason,
      'source': 'fallback',
    };
  }

  /// Withdraw savings to M-Pesa
  Future<Map<String, dynamic>> withdrawToMpesa({
    required String phoneNumber,
    required double amount,
    String? userId,
    String? reason,
  }) async {
    print('📡 API: Initiating withdrawal of KES $amount to $phoneNumber...');

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/paystack/withdraw'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'phoneNumber': phoneNumber,
              'amount': amount,
              'userId': userId,
              'reason': reason ?? 'Haba Haba Savings Withdrawal',
            }),
          )
          .timeout(_timeout);

      print('📡 API Response: ${response.statusCode}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        throw Exception(
            data['error'] ?? data['message'] ?? 'Withdrawal failed');
      }
    } catch (e) {
      print('❌ API Error: $e');
      rethrow;
    }
  }

  /// Check backend health
  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/health'),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
