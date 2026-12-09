/// 纯 Dart 轻量级观察者混入，使引擎内核完全解耦 Flutter 依赖。
typedef VoidCallback = void Function();

mixin EngineObservable {
  final List<VoidCallback> _listeners = <VoidCallback>[];
  bool _disposed = false;

  bool get isDisposed => _disposed;

  void addListener(VoidCallback listener) {
    if (_disposed) return;
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  void notifyListeners() {
    if (_disposed || _listeners.isEmpty) return;
    // 复制列表避免回调中修改监听集合触发并发异常
    final snapshot = List<VoidCallback>.from(_listeners);
    for (final listener in snapshot) {
      listener();
    }
  }

  void disposeObservable() {
    _listeners.clear();
    _disposed = true;
  }
}
