import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/repository_providers.dart';
import '../../../domain/models/scan_history_entry.dart';

/// Yerel tarama geçmişi kayıtlarını sağlayan provider.
final scanHistoryProvider = FutureProvider<List<ScanHistoryEntry>>((ref) {
  return ref.read(scanHistoryRepositoryProvider).getAll();
});
