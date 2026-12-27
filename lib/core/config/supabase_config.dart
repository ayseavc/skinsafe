import 'package:supabase_flutter/supabase_flutter.dart';

/// Opsiyonel Supabase yapılandırması ve güvenli başlatma yardımcısı.
class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.anonKey});

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _isInitialized = false;

  final String url;
  final String anonKey;

  /// Derleme zamanında verilen ortam değişkenleriyle yapılandırma örneği.
  static const SupabaseConfig fromEnvironment = SupabaseConfig(
    url: _envUrl,
    anonKey: _envAnonKey,
  );

  bool get isConfigured => url.trim().isNotEmpty && anonKey.trim().isNotEmpty;

  static bool get isInitialized => _isInitialized;

  /// Supabase değerleri tanımlıysa istemciyi başlatır; değilse sessizce geçer.
  static Future<bool> initializeIfConfigured({
    SupabaseConfig config = fromEnvironment,
  }) async {
    if (!config.isConfigured) {
      return false;
    }
    if (_isInitialized) {
      return true;
    }
    await Supabase.initialize(
      url: config.url.trim(),
      publishableKey: config.anonKey.trim(),
    );
    _isInitialized = true;
    return true;
  }
}
