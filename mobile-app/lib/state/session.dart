import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/api.dart';
import '../models/json.dart';
import '../models/profile.dart';

enum SessionStage { loading, signedOut, signedIn, unavailable }

class SessionController extends ChangeNotifier {
  SessionController(this.api) {
    api.onUnauthorized = _expire;
  }

  static const _tokenKey = 'fittrack_session';
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final FitTrackApi api;

  SessionStage stage = SessionStage.loading;
  Profile? profile;
  String? error;

  Future<void> restore() async {
    stage = SessionStage.loading;
    error = null;
    notifyListeners();
    try {
      api.token = await _storage.read(key: _tokenKey);
      if (api.token == null) {
        stage = SessionStage.signedOut;
      } else {
        profile = await api.profile();
        stage = SessionStage.signedIn;
      }
    } on ApiException catch (exception) {
      if (exception.status == 401) {
        await _clear();
      } else {
        stage = SessionStage.unavailable;
        error = exception.message;
      }
    } catch (_) {
      stage = SessionStage.unavailable;
      error = 'Не удалось открыть сохранённую сессию.';
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final token = await api.login(email, password);
    api.token = token;
    try {
      profile = await api.profile();
      await _storage.write(key: _tokenKey, value: token);
      stage = SessionStage.signedIn;
      notifyListeners();
    } catch (_) {
      api.token = null;
      profile = null;
      rethrow;
    }
  }

  Future<void> updateProfile(Json form) async {
    profile = await api.updateProfile(form);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } on ApiException catch (exception) {
      if (exception.status != 401) {
        rethrow;
      }
    }
    await _clear();
    notifyListeners();
  }

  Future<void> _expire(String? requestToken) async {
    if (stage == SessionStage.signedIn && api.token == requestToken) {
      await _clear();
      notifyListeners();
    }
  }

  Future<void> _clear() async {
    api.token = null;
    profile = null;
    stage = SessionStage.signedOut;
    await _storage.delete(key: _tokenKey);
  }
}
