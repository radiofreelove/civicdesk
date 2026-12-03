import 'dart:convert';

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';

/// Offline-first repository loading the compiled Searchlight registry bundle
/// directly from Flutter's bundled assets (zero network calls, zero storage).
class OfflineRegistryRepository {
  OfflineRegistryRepository({
    AssetBundle? assetBundle,
    this.assetPath = 'assets/registry_bundle.json',
    CivicRegistryBundle? preloadedBundle,
  }) : _assetBundle = assetBundle ?? rootBundle,
       _cached = preloadedBundle;

  final AssetBundle _assetBundle;
  final String assetPath;
  CivicRegistryBundle? _cached;

  CivicRegistryBundle? get currentBundle => _cached;

  Future<CivicRegistryBundle> load() async {
    if (_cached != null) return _cached!;
    final raw = await _assetBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final bundle = CivicRegistryBundle.fromJson(decoded);
    _cached = bundle;
    return bundle;
  }
}
