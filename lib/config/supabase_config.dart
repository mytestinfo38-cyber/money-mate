/// MONEY MATE Supabase client configuration.
///
/// These are public client values. Never place a Supabase secret/service-role
/// key in a mobile application. Row access is protected by database RLS.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://svhorhubpznhxviuabep.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_w9flHSW_Rruxlkb2WfIDqg_RjCEvx-b',
  );

  static bool get isConfigured =>
      url.startsWith('https://') &&
      publishableKey.startsWith('sb_publishable_');
}
