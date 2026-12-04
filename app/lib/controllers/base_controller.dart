import 'package:flutter/foundation.dart';

/// 모든 Controller 의 바탕. 화면(View)이 닫힌 뒤 늦게 온 응답이 notifyListeners 를 부르지 않게 막는다.
abstract class BaseController extends ChangeNotifier {
  bool _disposed = false;
  bool get disposed => _disposed;

  /// 상태를 바꾼 뒤 View 에 다시 그리라고 알린다
  @protected
  void update() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
