/// Zero-JS theme preference passed through optional form submission.
enum CivicThemeMode {
  auto('auto'),
  day('day'),
  night('night');

  const CivicThemeMode(this.value);
  final String value;

  static CivicThemeMode parse(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final mode in CivicThemeMode.values) {
      if (mode.value == normalized) {
        return mode;
      }
    }
    return CivicThemeMode.auto;
  }
}
