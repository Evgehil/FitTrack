import 'package:dio/dio.dart';
import 'package:fittrack/models/json.dart';
import 'package:fittrack/services/api.dart';

class TestApi {
  TestApi({String role = 'USER'}) {
    final client = Dio(BaseOptions(baseUrl: 'https://fittrack.test'));
    client.interceptors.add(InterceptorsWrapper(onRequest: _intercept));
    api = FitTrackApi(client: client);
    respond('GET', '/profile', {
      'name': 'Тестовый пользователь',
      'email': 'user@fittrack.test',
      'role': role,
    });
    respond('GET', '/dashboard', dashboard());
  }

  late final FitTrackApi api;
  final List<RequestOptions> requests = [];
  final _routes = <String, (int, Object?) Function(RequestOptions)>{};

  void respond(String method, String path, Object? data, {int status = 200}) {
    respondWith(method, path, (_) => (status, data));
  }

  void respondWith(
    String method,
    String path,
    (int, Object?) Function(RequestOptions) reply,
  ) {
    _routes['$method /api$path'] = reply;
  }

  RequestOptions lastRequest(String method, String path) => requests.lastWhere(
    (request) => request.method == method && request.path == '/api$path',
  );

  void _intercept(RequestOptions request, RequestInterceptorHandler handler) {
    requests.add(request);
    final route = '${request.method} ${request.path}';
    final reply = _routes[route];
    if (reply == null) {
      handler.reject(
        DioException(
          requestOptions: request,
          error: StateError('Unexpected request: $route'),
        ),
      );
      return;
    }

    final (status, data) = reply(request);
    final response = Response<Object?>(
      requestOptions: request,
      statusCode: status,
      data: data,
    );
    if (status >= 400) {
      handler.reject(
        DioException.badResponse(
          statusCode: status,
          requestOptions: request,
          response: response,
        ),
      );
    } else {
      handler.resolve(response);
    }
  }
}

const noMacros = {'calories': 0, 'protein': 0, 'fat': 0, 'carbs': 0};

Json dashboard({
  Json? target,
  int? estimate,
  Json consumed = noMacros,
  List<Json> meals = const [],
  List<Json> workouts = const [],
}) => {
  'consumed': consumed,
  'target': target,
  'estimatedEnergyCalories': estimate,
  'recentMeals': meals,
  'recentWorkouts': workouts,
};
