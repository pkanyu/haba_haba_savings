import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://vvwuiconoayjtfocqent.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZ2d3VpY29ub2F5anRmb2NxZW50Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA5OTczMTUsImV4cCI6MjA3NjU3MzMxNX0.T_ooQGj6NEyvZF-Vkd12cbG4GAvvjMea5KS9U5nDALo';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      debug: true, // Set to false in production
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
