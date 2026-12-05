import 'package:flutter/foundation.dart';

/// Volatile, RAM-only store holding user-entered form/notice values and
/// optional-field disclosure toggles within the active session.
///
/// Zero disk, preferences, SQLite, or Web Storage persistence is performed;
/// calling [wipe] (including automatically on Quick Exit) clears every byte.
class VaultMemoryStore extends ChangeNotifier {
  VaultMemoryStore();

  static final VaultMemoryStore instance = VaultMemoryStore();

  final Map<String, String> _facts = {};
  final Set<String> _omittedOptionalIds = {};
  bool? _benefitDeemingOverride;

  Map<String, String> get facts => Map<String, String>.unmodifiable(_facts);

  Set<String> get omittedOptionalIds =>
      Set<String>.unmodifiable(_omittedOptionalIds);

  bool? get benefitDeemingOverride => _benefitDeemingOverride;

  String valueFor(String fieldId, {String? fallback}) =>
      _facts[fieldId] ?? fallback ?? '';

  void setFact(String fieldId, String value) {
    if (_facts[fieldId] == value) return;
    _facts[fieldId] = value;
    notifyListeners();
  }

  void setOptionalIncluded(String fieldId, bool included) {
    final changed = included
        ? _omittedOptionalIds.remove(fieldId)
        : _omittedOptionalIds.add(fieldId);
    if (changed) notifyListeners();
  }

  void setBenefitDeemingOverride(bool? value) {
    if (_benefitDeemingOverride == value) return;
    _benefitDeemingOverride = value;
    notifyListeners();
  }

  /// Replaces every entered fact with a decrypted `.civicbundle` payload.
  void replaceAll({
    required Map<String, String> facts,
    Set<String> omittedOptionalIds = const {},
    bool? benefitDeeming,
  }) {
    _facts
      ..clear()
      ..addAll(facts);
    _omittedOptionalIds
      ..clear()
      ..addAll(omittedOptionalIds);
    _benefitDeemingOverride = benefitDeeming;
    notifyListeners();
  }

  void wipe() {
    if (_facts.isEmpty &&
        _omittedOptionalIds.isEmpty &&
        _benefitDeemingOverride == null) {
      return;
    }
    _facts.clear();
    _omittedOptionalIds.clear();
    _benefitDeemingOverride = null;
    notifyListeners();
  }
}
