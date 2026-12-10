import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Следит, есть ли поверх корневого экрана другие маршруты (шторки, диалоги,
/// страницы), включая время их анимации открытия и закрытия.
///
/// `value == true`, пока хотя бы один такой маршрут не полностью закрыт.
class RouteActivityObserver extends NavigatorObserver
    implements ValueListenable<bool> {
  final _active = ValueNotifier<bool>(false);
  final Map<Route<dynamic>, VoidCallback> _tracked = {};

  @override
  bool get value => _active.value;

  @override
  void addListener(VoidCallback listener) => _active.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _active.removeListener(listener);

  void _sync() => _active.value = _tracked.isNotEmpty;

  void _track(Route<dynamic> route) {
    if (route is! ModalRoute || _tracked.containsKey(route)) return;
    final animation = route.animation;
    if (animation == null) return;
    void onStatus(AnimationStatus status) {
      if (status == AnimationStatus.dismissed) _untrack(route);
    }

    animation.addStatusListener(onStatus);
    _tracked[route] = () => animation.removeStatusListener(onStatus);
    _sync();
  }

  void _untrack(Route<dynamic> route) {
    final detach = _tracked.remove(route);
    if (detach == null) return;
    detach();
    _sync();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Корневой маршрут (без предыдущего) не считается «поверх».
    if (previousRoute != null) _track(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _untrack(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _untrack(oldRoute);
    if (newRoute != null && _tracked.isNotEmpty) _track(newRoute);
  }

  void dispose() {
    for (final detach in _tracked.values) {
      detach();
    }
    _tracked.clear();
    _active.dispose();
  }
}
