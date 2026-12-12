// Supabase client config (sirf publishable key yahan rakho — secret key kabhi client app mein mat daalo).
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://zbvdhbhldnrosotymwcv.supabase.co';
  static const String publishableKey =
      'sb_publishable_YUJsYmauHl1HBPHP972AQA_xwOEtJ5e';

  // Deep-link redirect for Android OAuth callback (AndroidManifest.xml se match karta hai).
  static const String oauthRedirectUrl = 'io.supabase.coreup://login-callback';

  // Google Cloud Console ka Web OAuth Client ID (CoreUp project) — native 1-tap Gmail chooser popup ke liye.
  static const String googleWebClientId =
      '405670163908-4lp4fgjirbbu4ofs175j2q7absecdcja.apps.googleusercontent.com';
}
