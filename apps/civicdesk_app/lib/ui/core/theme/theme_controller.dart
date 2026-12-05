import 'dart:async';

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

/// 100% RAM-only theme controller (zero disk writes, zero cookies, zero GPS).
///
/// Defaults to OS [ThemeMode.system] (`prefers-color-scheme`) and offers
/// opt-in offline NOAA [ThemePreference.solarAuto] with exact sunrise/sunset
/// transition timers plus [AppLifecycleState.resumed] wake-up rechecks.
class CivicThemeController extends ChangeNotifier with WidgetsBindingObserver {
  CivicThemeController({
    JurisdictionConfig jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    DateTime Function()? clock,
    this.overrideCoordinates,
    this.observeLifecycle = true,
  }) : defaultJurisdiction = jurisdiction,
       _activeJurisdiction = jurisdiction,
       _clock = clock ?? DateTime.now {
    if (observeLifecycle) {
      WidgetsBinding.instance.addObserver(this);
    }
  }

  final JurisdictionConfig defaultJurisdiction;
  JurisdictionConfig _activeJurisdiction;
  final DateTime Function() _clock;
  final SolarCoordinates? overrideCoordinates;
  final bool observeLifecycle;

  ThemePreference _preference = ThemePreference.system;
  SolarScheduleSnapshot? _solarSnapshot;
  Timer? _solarTimer;

  JurisdictionConfig get jurisdiction => _activeJurisdiction;
  JurisdictionConfig get activeJurisdiction => _activeJurisdiction;
  ThemePreference get preference => _preference;
  SolarScheduleSnapshot? get solarSnapshot => _solarSnapshot;

  ThemeMode get themeMode => switch (_preference) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
    ThemePreference.solarAuto =>
      (_solarSnapshot?.isNight ?? false) ? ThemeMode.dark : ThemeMode.light,
  };

  String get buttonLabel => switch (_preference) {
    ThemePreference.system => 'Theme: System',
    ThemePreference.solarAuto => 'Theme: Solar',
    ThemePreference.light => 'Theme: Light',
    ThemePreference.dark => 'Theme: Dark',
  };

  String get iconName => switch (_preference) {
    ThemePreference.system => 'monitor',
    ThemePreference.solarAuto => 'sunset',
    ThemePreference.light => 'sun',
    ThemePreference.dark => 'moon',
  };

  String get statusDescription {
    return switch (_preference) {
      ThemePreference.system => 'Following device setting (not saved).',
      ThemePreference.light => 'Light mode for this session only (not saved).',
      ThemePreference.dark => 'Dark mode for this session only (not saved).',
      ThemePreference.solarAuto => _buildSolarStatus(),
    };
  }

  void setJurisdiction(JurisdictionConfig next) {
    if (_activeJurisdiction.code == next.code) return;
    _activeJurisdiction = next;
    if (_preference == ThemePreference.solarAuto) {
      _cancelTimer();
      _recomputeSolarAndSchedule();
    }
    notifyListeners();
  }

  void setPreference(ThemePreference next) {
    _preference = next;
    _cancelTimer();
    if (next == ThemePreference.solarAuto) {
      _recomputeSolarAndSchedule();
    } else {
      _solarSnapshot = null;
    }
    notifyListeners();
  }

  /// Resets preference and active state back to defaults in RAM (e.g., on Quick Exit).
  void resetInMemory() {
    _activeJurisdiction = defaultJurisdiction;
    setPreference(ThemePreference.system);
  }

  /// Recalculates solar elevation immediately (used on wake from sleep and tests).
  void recheckSolarNow() {
    if (_preference != ThemePreference.solarAuto) return;
    _cancelTimer();
    _recomputeSolarAndSchedule();
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _preference == ThemePreference.solarAuto) {
      recheckSolarNow();
    }
  }

  void _recomputeSolarAndSchedule() {
    final nowLocal = _clock();
    final coords =
        overrideCoordinates ??
        SolarScheduleCalculator.resolveCoordinates(
          utcOffset: nowLocal.timeZoneOffset,
          fallbackJurisdiction: _activeJurisdiction,
        );
    final snapshot = SolarScheduleCalculator.evaluate(
      instantUtc: nowLocal.toUtc(),
      coordinates: coords,
    );
    _solarSnapshot = snapshot;

    final rawDelay = snapshot.nextTransitionUtc.difference(nowLocal.toUtc());
    final clampedMs = (rawDelay.inMilliseconds + 1000).clamp(1000, 86400000);
    _solarTimer = Timer(Duration(milliseconds: clampedMs), () {
      if (_preference == ThemePreference.solarAuto) {
        recheckSolarNow();
      }
    });
  }

  String _buildSolarStatus() {
    final snap = _solarSnapshot;
    if (snap == null) {
      return 'Solar Auto active (not saved).';
    }
    final modeWord = snap.isNight ? 'Dark' : 'Light';
    final nextWord = snap.isNight ? 'Sunrise' : 'Sunset';
    final nextLocal = snap.nextTransitionUtc.toLocal();
    return 'Solar Auto ($modeWord · $nextWord ${_formatClock(nextLocal)}, not saved).';
  }

  static String _formatClock(DateTime dt) {
    final hour24 = dt.hour;
    final suffix = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour12:$min $suffix';
  }

  void _cancelTimer() {
    _solarTimer?.cancel();
    _solarTimer = null;
  }

  @override
  void dispose() {
    _cancelTimer();
    if (observeLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }
}
