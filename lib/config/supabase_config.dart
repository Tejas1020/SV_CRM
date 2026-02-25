import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://ymzfaktdgcpoegmzclul.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InltemZha3RkZ2Nwb2VnbXpjbHVsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA1NTU1NzcsImV4cCI6MjA3NjEzMTU3N30.3CpW28HY93BwlNWzvb03KlHlOU1GCfN6PY4W4tzBjKQ';

  // Service role key - ONLY use for admin operations, never expose to regular users
  // TODO: Replace with your actual service role key from Supabase Dashboard > Settings > API
  static const String supabaseServiceRoleKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InltemZha3RkZ2Nwb2VnbXpjbHVsIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2MDU1NTU3NywiZXhwIjoyMDc2MTMxNTc3fQ.HIEuRjN8ZrI1qLcxzzhLhvfBb7-d76n7Co1KScCNDcM';

  static SupabaseClient get client => Supabase.instance.client;

  // Admin client for admin operations (listing users, etc.)
  static SupabaseClient get adminClient => SupabaseClient(
    supabaseUrl,
    supabaseServiceRoleKey,
    authOptions: const AuthClientOptions(authFlowType: AuthFlowType.pkce),
  );

  static Future<void> initialize() async {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
}
