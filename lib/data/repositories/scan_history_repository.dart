import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/scan_history_entry.dart';

/// SharedPreferences tabanlı tarama geçmişi repository'si.
class ScanHistoryRepository {
  const ScanHistoryRepository();

  static const String storageKey = 'skinsafe_scan_history_v1';
  static const int maxEntries = 100;

  Future<List<ScanHistoryEntry>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return <ScanHistoryEntry>[];

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (item) => ScanHistoryEntry.fromJson(item as Map<String, dynamic>),
          )
          .toList()
        ..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
    } catch (_) {
      return <ScanHistoryEntry>[];
    }
  }

  Future<void> addEntry(ScanHistoryEntry entry) async {
    final items = await getAll();
    items.insert(0, entry);
    if (items.length > maxEntries) {
      items.removeRange(maxEntries, items.length);
    }
    await _saveAll(items);
  }

  Future<void> deleteById(String id) async {
    final items = await getAll();
    items.removeWhere((e) => e.id == id);
    await _saveAll(items);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }

  Future<void> _saveAll(List<ScanHistoryEntry> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }
}
