import 'package:flutter_test/flutter_test.dart';
import 'package:skinsafe/core/config/supabase_config.dart';

void main() {
  group('SupabaseConfig', () {
    test('reports isConfigured false when URL or anonKey is empty', () {
      const empty = SupabaseConfig(url: '', anonKey: '');
      const missingKey = SupabaseConfig(
        url: 'https://example.supabase.co',
        anonKey: '   ',
      );
      const complete = SupabaseConfig(
        url: 'https://example.supabase.co',
        anonKey: 'anon-key-123',
      );

      expect(empty.isConfigured, isFalse);
      expect(missingKey.isConfigured, isFalse);
      expect(complete.isConfigured, isTrue);
    });

    test(
      'initializeIfConfigured returns false without throwing when empty',
      () async {
        final result = await SupabaseConfig.initializeIfConfigured(
          config: const SupabaseConfig(url: '', anonKey: ''),
        );
        expect(result, isFalse);
      },
    );
  });
}
