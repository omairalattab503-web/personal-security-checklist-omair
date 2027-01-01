/// Neutral, RAM-only age eligibility check for self-service cloud accounts.
///
/// Privacy & Child-Safety Guarantees:
/// - Default conservative threshold is **18+** (`minimumAccountAge = 18`).
/// - Evaluates eligibility purely in memory from the user-entered birth year.
/// - **NEVER persists birth year or birth date** to SharedPreferences,
///   SecureStorage, Firestore, analytics, or crash logs.
/// - Users who do not meet the self-service threshold retain **100% Guest Mode**
///   access with zero personal data collection.
class AgeEligibilityGuard {
  const AgeEligibilityGuard._();

  /// Approved conservative self-service cloud account threshold.
  static const int minimumAccountAge = 18;

  /// Returns `true` if a user born in [birthYear] is definitely at least
  /// [minimumAge] years old as of [now] (conservative boundary: requires
  /// `now.year - birthYear > minimumAge`, OR exact threshold if the user also
  /// confirms their birthday has already passed this year).
  static bool isEligibleByBirthYear({
    required int? birthYear,
    required bool birthdayPassedThisYear,
    int minimumAge = minimumAccountAge,
    DateTime? now,
  }) {
    if (birthYear == null) return false;
    final currentYear = (now ?? DateTime.now().toUtc()).year;
    if (birthYear < 1900 || birthYear > currentYear) return false;
    final age = currentYear - birthYear - (birthdayPassedThisYear ? 0 : 1);
    return age >= minimumAge;
  }

  /// Validates that a raw text birth year string is a plausible 4-digit year.
  static int? parseBirthYear(String raw, {DateTime? now}) {
    final trimmed = raw.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(trimmed)) return null;
    final year = int.tryParse(trimmed);
    if (year == null) return null;
    final currentYear = (now ?? DateTime.now().toUtc()).year;
    if (year < 1900 || year > currentYear) return null;
    return year;
  }
}
