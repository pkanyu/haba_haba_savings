class ApiConstants {
  static const String baseUrl = 'https://haba-haba-backend.vercel.app';

  static const String analyzeRoundup = '/api/ai/analyze-roundup';
  static const String paystackInitialize = '/api/paystack/initialize';
  static const String paystackVerify = '/api/paystack/verify';
  static const String paystackWithdraw = '/api/paystack/withdraw';

  static const Duration timeout = Duration(seconds: 30);
}
