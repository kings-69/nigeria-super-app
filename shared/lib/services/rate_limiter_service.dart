class RateLimiter {
  static final Map<String, List<DateTime>> _log = {};

  /// Returns true if the action is allowed, false if rate limit hit.
  static bool isAllowed(String key, {
    required int maxCalls,
    required int windowSeconds,
  }) {
    final now = DateTime.now();
    final window = Duration(seconds: windowSeconds);
    final timestamps = _log[key] ?? [];
    timestamps.removeWhere((t) => now.difference(t) > window);
    if (timestamps.length >= maxCalls) {
      _log[key] = timestamps;
      return false;
    }
    timestamps.add(now);
    _log[key] = timestamps;
    return true;
  }

  /// Clear rate limit for a specific key (e.g. after successful verification).
  static void clear(String key) => _log.remove(key);

  /// Clear all rate limits (e.g. on sign out).
  static void clearAll() => _log.clear();
}
