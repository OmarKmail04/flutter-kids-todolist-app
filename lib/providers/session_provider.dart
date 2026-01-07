import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionProvider extends ChangeNotifier {
  static const _kLastRole = 'lastRole'; // 'parent' | 'child'
  static const _kLastChildId = 'lastChildId';

  String? _lastRole;
  String? _lastChildId;
  bool _loaded = false;

  String? get lastRole => _lastRole;
  String? get lastChildId => _lastChildId;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _lastRole = prefs.getString(_kLastRole);
    _lastChildId = prefs.getString(_kLastChildId);
    _loaded = true;
    notifyListeners();
  }

  Future<void> setRole(String role) async {
    _lastRole = role;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastRole, role);
    notifyListeners();
  }

  Future<void> setLastChildId(String childId) async {
    _lastChildId = childId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastChildId, childId);
    notifyListeners();
  }

  Future<void> clearChild() async {
    _lastChildId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLastChildId);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _lastRole = null;
    _lastChildId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLastRole);
    await prefs.remove(_kLastChildId);
    notifyListeners();
  }
}
