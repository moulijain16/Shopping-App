import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WishlistService {
  WishlistService._();
  static final WishlistService instance = WishlistService._();

  static const _storageKey = 'wishlist_items_v1';
  final ValueNotifier<List<Map<String, dynamic>>> items = ValueNotifier([]);
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storageKey) ?? <String>[];
    items.value = raw
        .map((e) {
          try {
            return Map<String, dynamic>.from(jsonDecode(e) as Map);
          } catch (_) {
            return <String, dynamic>{};
          }
        })
        .where((m) => (m['Name'] ?? '').toString().isNotEmpty)
        .toList();
  }

  bool isWishlisted(String productName) {
    return items.value.any(
      (item) => (item['Name'] ?? '').toString() == productName,
    );
  }

  Future<void> toggle(Map<String, dynamic> product) async {
    await ensureLoaded();
    final name = (product['Name'] ?? '').toString();
    if (name.isEmpty) return;

    final current = List<Map<String, dynamic>>.from(items.value);
    final index = current.indexWhere(
      (item) => (item['Name'] ?? '').toString() == name,
    );
    if (index >= 0) {
      current.removeAt(index);
    } else {
      current.insert(0, Map<String, dynamic>.from(product));
    }
    items.value = current;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      current.map((e) => jsonEncode(e)).toList(),
    );
  }
}
