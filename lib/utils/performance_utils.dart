import 'dart:async';
import 'package:flutter/material.dart';

/// Performance optimization utilities for the app
class PerformanceUtils {
  // Cache storage
  static final Map<String, CacheEntry> _cache = {};

  // Debounce timers
  static final Map<String, Timer?> _debounceTimers = {};

  /// Cache data with expiration
  static void cacheData(
    String key,
    dynamic data, {
    Duration ttl = const Duration(minutes: 5),
  }) {
    _cache[key] = CacheEntry(data: data, expiry: DateTime.now().add(ttl));
  }

  /// Get cached data if available and not expired
  static T? getCachedData<T>(String key) {
    final entry = _cache[key];
    if (entry == null) return null;

    if (DateTime.now().isAfter(entry.expiry)) {
      _cache.remove(key);
      return null;
    }

    return entry.data as T?;
  }

  /// Clear specific cache entry
  static void clearCache(String key) {
    _cache.remove(key);
  }

  /// Clear all cache
  static void clearAllCache() {
    _cache.clear();
  }

  /// Debounce function calls
  static void debounce(
    String key,
    Function() callback, {
    Duration duration = const Duration(milliseconds: 300),
  }) {
    _debounceTimers[key]?.cancel();
    _debounceTimers[key] = Timer(duration, callback);
  }

  /// Throttle function calls
  static void throttle(
    String key,
    Function() callback, {
    Duration duration = const Duration(milliseconds: 500),
  }) {
    if (_debounceTimers[key]?.isActive ?? false) {
      return;
    }

    callback();
    _debounceTimers[key] = Timer(duration, () {});
  }

  /// Batch async operations
  static Future<List<T>> batchOperations<T>(
    List<Future<T> Function()> operations, {
    int batchSize = 5,
  }) async {
    final results = <T>[];

    for (var i = 0; i < operations.length; i += batchSize) {
      final batch = operations.skip(i).take(batchSize);
      final batchResults = await Future.wait(batch.map((op) => op()));
      results.addAll(batchResults);
    }

    return results;
  }

  /// Clean up resources
  static void dispose() {
    for (var timer in _debounceTimers.values) {
      timer?.cancel();
    }
    _debounceTimers.clear();
  }
}

/// Cache entry with expiration
class CacheEntry {
  final dynamic data;
  final DateTime expiry;

  CacheEntry({required this.data, required this.expiry});
}

/// Lazy loading controller for paginated data
class LazyLoadController<T> extends ChangeNotifier {
  final Future<List<T>> Function(int page, int pageSize) loadData;
  final int pageSize;

  List<T> _items = [];
  int _currentPage = 0;
  bool _isLoading = false;
  bool _hasMore = true;

  LazyLoadController({required this.loadData, this.pageSize = 20});

  List<T> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;

  Future<void> loadMore() async {
    if (_isLoading || !_hasMore) return;

    _isLoading = true;
    notifyListeners();

    try {
      final newItems = await loadData(_currentPage, pageSize);

      if (newItems.length < pageSize) {
        _hasMore = false;
      }

      _items.addAll(newItems);
      _currentPage++;
    } catch (e) {
      print('Error loading more data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    _items.clear();
    _currentPage = 0;
    _hasMore = true;
    await loadMore();
  }

  @override
  void dispose() {
    _items.clear();
    super.dispose();
  }
}

/// Optimized list item builder with keys
Widget buildOptimizedListItem({
  required int index,
  required Widget child,
  String? keyPrefix,
}) {
  return RepaintBoundary(
    key: ValueKey('${keyPrefix ?? 'item'}_$index'),
    child: child,
  );
}

/// Debounced search text field
class DebouncedTextField extends StatefulWidget {
  final String? hintText;
  final Duration debounceTime;
  final Function(String) onChanged;
  final TextEditingController? controller;
  final InputDecoration? decoration;

  const DebouncedTextField({
    super.key,
    this.hintText,
    this.debounceTime = const Duration(milliseconds: 300),
    required this.onChanged,
    this.controller,
    this.decoration,
  });

  @override
  State<DebouncedTextField> createState() => _DebouncedTextFieldState();
}

class _DebouncedTextFieldState extends State<DebouncedTextField> {
  Timer? _debounceTimer;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onTextChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(widget.debounceTime, () {
      widget.onChanged(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onTextChanged,
      decoration:
          widget.decoration ??
          InputDecoration(
            hintText: widget.hintText,
            border: const OutlineInputBorder(),
          ),
    );
  }
}

