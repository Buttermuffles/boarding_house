/// In-memory LRU-style response cache with TTL expiry.
///
/// Usage:
///   final cache = AppCache.instance;
///   final result = await cache.getOrFetch(
///     key: 'dashboard_$landlordId',
///     ttl: const Duration(minutes: 2),
///     fetch: () => _repo.getLandlordDashboard(landlordId),
///   );
library;

class _CacheEntry<T> {
  final T value;
  final DateTime expiresAt;
  _CacheEntry(this.value, Duration ttl)
      : expiresAt = DateTime.now().add(ttl);

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class AppCache {
  AppCache._();
  static final AppCache instance = AppCache._();

  final Map<String, _CacheEntry<dynamic>> _store = {};
  static const int _maxSize = 200;

  /// Returns a cached value or calls [fetch], caches, and returns its result.
  Future<T> getOrFetch<T>({
    required String key,
    required Future<T> Function() fetch,
    Duration ttl = const Duration(minutes: 2),
  }) async {
    final entry = _store[key];
    if (entry != null && !entry.isExpired) {
      return entry.value as T;
    }
    final value = await fetch();
    _put(key, value, ttl);
    return value;
  }

  /// Returns a cached value synchronously, or null on miss/expiry.
  T? get<T>(String key) {
    final entry = _store[key];
    if (entry == null || entry.isExpired) return null;
    return entry.value as T;
  }

  /// Store a value under [key] with [ttl].
  void put<T>(String key, T value, {Duration ttl = const Duration(minutes: 2)}) {
    _put(key, value, ttl);
  }

  /// Invalidate a single key.
  void invalidate(String key) => _store.remove(key);

  /// Invalidate all keys whose name starts with [prefix].
  void invalidatePrefix(String prefix) {
    _store.removeWhere((k, _) => k.startsWith(prefix));
  }

  /// Clear everything.
  void clear() => _store.clear();

  void _put<T>(String key, T value, Duration ttl) {
    if (_store.length >= _maxSize) {
      // Evict oldest entries first
      final oldest = _store.entries
          .toList()
        ..sort((a, b) => a.value.expiresAt.compareTo(b.value.expiresAt));
      for (var i = 0; i < 20 && i < oldest.length; i++) {
        _store.remove(oldest[i].key);
      }
    }
    _store[key] = _CacheEntry<T>(value, ttl);
  }
}
