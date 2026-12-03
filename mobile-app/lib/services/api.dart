import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/catalog.dart';
import '../models/dashboard.dart';
import '../models/json.dart';
import '../models/meal.dart';
import '../models/profile.dart';
import '../models/workout.dart';

class ApiException implements Exception {
  const ApiException(this.message, this.status);

  final String message;
  final int? status;

  @override
  String toString() => message;
}

class FitTrackApi {
  FitTrackApi({Dio? client})
    : _http =
          client ??
          Dio(
            BaseOptions(
              baseUrl: const String.fromEnvironment(
                'FITTRACK_API_URL',
                defaultValue: kDebugMode ? 'http://10.0.2.2:8080' : '',
              ).replaceFirst(RegExp(r'/+$'), ''),
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 12),
            ),
          );

  final Dio _http;
  String? token;
  Future<void> Function(String?)? onUnauthorized;

  Future<void> register(String name, String email, String password) async {
    await _request(
      'POST',
      '/auth/register',
      data: {'name': name, 'email': email, 'password': password},
      authorized: false,
    );
  }

  Future<String> login(String email, String password) async {
    final result = await _request(
      'POST',
      '/auth/login',
      data: {'email': email, 'password': password},
      authorized: false,
    );
    return (result as Json)['token'] as String;
  }

  Future<void> logout() async {
    await _request('POST', '/auth/logout');
  }

  Future<Profile> profile() => _object('GET', '/profile', Profile.fromJson);

  Future<Profile> updateProfile(Json form) =>
      _object('PUT', '/profile', Profile.fromJson, data: form);

  Future<Dashboard> dashboard(DateTime date) => _object(
    'GET',
    '/dashboard',
    Dashboard.fromJson,
    query: {'date': _apiDate(date)},
  );

  Future<List<Product>> foods({bool admin = false}) {
    return _list(admin ? '/admin/foods' : '/foods', Product.fromJson);
  }

  Future<Product> saveFood(Json form, {bool admin = false, int? id}) {
    final path = admin ? '/admin/foods' : '/foods';
    return _object(
      id == null ? 'POST' : 'PUT',
      id == null ? path : '$path/$id',
      Product.fromJson,
      data: form,
    );
  }

  Future<void> deleteFood(int id) async {
    await _request('DELETE', '/admin/foods/$id');
  }

  Future<List<Exercise>> exercises({bool admin = false}) {
    return _list(admin ? '/admin/exercises' : '/exercises', Exercise.fromJson);
  }

  Future<Exercise> saveExercise(Json form, {int? id}) => _object(
    id == null ? 'POST' : 'PUT',
    id == null ? '/admin/exercises' : '/admin/exercises/$id',
    Exercise.fromJson,
    data: form,
  );

  Future<void> deleteExercise(int id) async {
    await _request('DELETE', '/admin/exercises/$id');
  }

  Future<MealDay> meals(DateTime date) => _object(
    'GET',
    '/meals',
    MealDay.fromJson,
    query: {'date': _apiDate(date)},
  );

  Future<void> addMeal(
    DateTime date,
    MealKind kind,
    List<PortionDraft> items,
  ) async {
    await _request(
      'POST',
      '/meals',
      data: {
        'date': _apiDate(date),
        'type': kind.code,
        'items': items.map((item) => item.toJson()).toList(),
      },
    );
  }

  Future<List<Workout>> workouts() => _list('/workouts', Workout.fromJson);

  Future<Workout> workout(int id) =>
      _object('GET', '/workouts/$id', Workout.fromJson);

  Future<void> addWorkout(
    DateTime performedAt,
    List<ExerciseDraft> entries,
  ) async {
    await _request(
      'POST',
      '/workouts',
      data: {
        'performedAt': performedAt.toIso8601String(),
        'entries': entries.map((entry) => entry.toJson()).toList(),
      },
    );
  }

  Future<void> deleteWorkout(int id) async {
    await _request('DELETE', '/workouts/$id');
  }

  Future<T> _object<T>(
    String method,
    String path,
    T Function(Json) parse, {
    Json? data,
    Json? query,
  }) async =>
      parse(await _request(method, path, data: data, query: query) as Json);

  Future<List<T>> _list<T>(String path, T Function(Json) parse) async {
    return readJsonList(await _request('GET', path), parse);
  }

  Future<Object?> _request(
    String method,
    String path, {
    Json? data,
    Json? query,
    bool authorized = true,
  }) async {
    if (_http.options.baseUrl.isEmpty) {
      throw const ApiException(
        'Укажите HTTPS-адрес сервера FitTrack при сборке.',
        null,
      );
    }
    final sessionToken = authorized ? token : null;
    try {
      final response = await _http.request<Object?>(
        '/api$path',
        data: data,
        queryParameters: query,
        options: Options(
          method: method,
          headers: sessionToken == null
              ? null
              : {'Authorization': 'Bearer $sessionToken'},
        ),
      );
      return response.data;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (authorized && status == 401) {
        await onUnauthorized?.call(sessionToken);
      }
      final body = error.response?.data;
      final detail = body is Json ? body['detail'] : null;
      final fallback = switch (status) {
        400 => 'Проверьте значения полей формы.',
        401 => 'Сессия завершена. Войдите снова.',
        403 => 'У вас нет доступа к этой операции.',
        404 => 'Запись не найдена.',
        409 => 'Запись с такими данными уже существует.',
        null => 'Не удалось подключиться к серверу FitTrack.',
        _ => 'Сервер не смог обработать запрос. Повторите попытку.',
      };
      throw ApiException(
        detail is String && detail.isNotEmpty ? detail : fallback,
        status,
      );
    }
  }
}

String _apiDate(DateTime date) => date.toIso8601String().substring(0, 10);
