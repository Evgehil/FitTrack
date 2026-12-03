import 'package:fittrack/main.dart';
import 'package:fittrack/models/json.dart';
import 'package:fittrack/models/profile.dart';
import 'package:fittrack/state/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_api.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets(
    'registers, handles invalid credentials, restores and signs out',
    (tester) async {
      final server = TestApi();
      server.respond('POST', '/auth/register', null, status: 201);
      server.respond('POST', '/auth/login', {
        'detail': 'Неверный email или пароль.',
      }, status: 401);
      server.respond('POST', '/auth/logout', null, status: 204);
      await openApp(tester, server);

      await tapText(tester, 'Зарегистрироваться');
      await tapText(tester, 'Создать аккаунт');
      expect(find.text('Введите email'), findsOneWidget);
      await enter(tester, 'Имя', 'Евгений');
      await enter(tester, 'Email', 'user@fittrack.test');
      await enter(tester, 'Пароль', 'test-password');
      await tapText(tester, 'Создать аккаунт');
      expect(server.lastRequest('POST', '/auth/register').data, {
        'name': 'Евгений',
        'email': 'user@fittrack.test',
        'password': 'test-password',
      });
      await tapText(tester, 'Войти');
      expect(find.text('Неверный email или пароль.'), findsOneWidget);

      server.respond('POST', '/auth/login', {'token': 'test-token'});
      await tapText(tester, 'Войти');
      expect(find.text('Главная'), findsOneWidget);
      expect(
        server.lastRequest('GET', '/profile').headers['Authorization'],
        'Bearer test-token',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await openApp(tester, server, resetStorage: false);
      expect(find.text('Главная'), findsOneWidget);
      await tapText(tester, 'Профиль');
      expect(find.text('Управление справочниками'), findsNothing);
      await tapText(tester, 'Выйти из аккаунта');
      expect(find.text('Войти'), findsOneWidget);
      expect(
        server.lastRequest('POST', '/auth/logout').headers['Authorization'],
        'Bearer test-token',
      );
      const storage = FlutterSecureStorage();
      expect(await storage.readAll(), isEmpty);
    },
  );

  testWidgets('saves a teen profile and shows its estimate on the dashboard', (
    tester,
  ) async {
    final server = TestApi();
    const target = {
      'calories': 2759,
      'protein': 206.9,
      'fat': 76.6,
      'carbs': 310.4,
    };
    const user = {
      'name': 'Тестовый пользователь',
      'email': 'user@fittrack.test',
      'role': 'USER',
      'sex': 'MALE',
      'heightCm': 175,
      'weightKg': 65,
    };
    server.respond('GET', '/profile', {
      ...user,
      'age': 18,
      'activity': 'MODERATE',
      'goal': 'MAINTAIN',
      'target': target,
    });
    server.respond('GET', '/dashboard', dashboard(target: target));
    server.respond('PUT', '/profile', {
      ...user,
      'age': 17,
      'energyActivity': 'ACTIVE',
      'estimatedEnergyCalories': 3240,
    });
    await openApp(tester, server, signedIn: true);

    await tapText(tester, 'Профиль');
    expect(find.text('Суточная норма'), findsOneWidget);
    await enter(tester, 'Возраст, лет', '17');
    expect(find.text('Цель'), findsNothing);
    final activity = find.byWidgetPredicate(
      (widget) => widget is DropdownButton<EnergyActivity>,
    );
    await tester.ensureVisible(activity);
    await tester.tap(activity);
    await tester.pumpAndSettle();
    await tapText(tester, 'Активный');
    await tapText(tester, 'Сохранить профиль');
    expect(server.lastRequest('PUT', '/profile').data, {
      'name': 'Тестовый пользователь',
      'age': 17,
      'heightCm': 175,
      'weightKg': 65,
      'sex': 'MALE',
      'energyActivity': 'ACTIVE',
    });
    expect(find.text('3240 ккал/сутки'), findsOneWidget);
    server.respond('GET', '/dashboard', dashboard(estimate: 3240));
    await tapText(tester, 'Главная');
    expect(find.text('3240 ккал/сутки'), findsOneWidget);
  });

  testWidgets('adds a searched product by weight and changes diary dates', (
    tester,
  ) async {
    final server = TestApi();
    const macros = {'calories': 180, 'protein': 15, 'fat': 6, 'carbs': 16.5};
    const product = {
      'id': 42,
      'name': 'Домашняя каша',
      'per100g': {'calories': 120, 'protein': 10, 'fat': 4, 'carbs': 11},
      'personal': true,
    };
    Json? meal;
    server.respond('GET', '/foods', [
      product,
      {...product, 'id': 43, 'name': 'Яблоко', 'personal': false},
    ]);
    server.respondWith('GET', '/meals', (request) {
      final date = request.queryParameters['date'];
      final hasMeal = meal?['date'] == date;
      return (
        200,
        {
          'date': date,
          'meals': hasMeal ? [meal] : [],
          'total': hasMeal ? macros : noMacros,
        },
      );
    });
    server.respondWith('POST', '/meals', (request) {
      final body = request.data as Json;
      meal = {
        'id': 1,
        'date': body['date'],
        'type': body['type'],
        'items': [
          {'productName': 'Домашняя каша', 'grams': 150, 'nutrition': macros},
        ],
        'total': macros,
      };
      return (201, meal);
    });
    await openApp(tester, server, signedIn: true);

    await tapText(tester, 'Питание');
    expect(find.text('За этот день записей пока нет'), findsOneWidget);
    await tapText(tester, 'Приём пищи');
    await tapText(tester, 'Добавить продукт');
    await enter(tester, 'Поиск по названию', 'КАША');
    expect(find.text('Яблоко'), findsNothing);
    await tapText(tester, 'Домашняя каша');
    await enter(tester, 'Вес порции, г', '150');
    await tapText(tester, 'Добавить');
    await tapText(tester, 'Сохранить приём пищи');

    final request = server.lastRequest('POST', '/meals');
    expect(request.data['items'], [
      {'productId': 42, 'grams': 150},
    ]);
    expect(request.data['type'], 'BREAKFAST');
    expect(find.text('Домашняя каша'), findsOneWidget);
    expect(find.text('180 ккал'), findsWidgets);
    await tester.tap(find.byTooltip('Предыдущий день'));
    await tester.pumpAndSettle();
    expect(find.text('За этот день записей пока нет'), findsOneWidget);
    await tester.tap(find.byTooltip('Следующий день'));
    await tester.pumpAndSettle();
    expect(find.text('Домашняя каша'), findsOneWidget);

    server.respond(
      'GET',
      '/dashboard',
      dashboard(consumed: macros, meals: [meal!]),
    );
    await tapText(tester, 'Главная');
    await tapText(tester, 'Завтрак');
    expect(find.text('Итого за день'), findsOneWidget);
  });

  testWidgets('filters, records, opens and deletes a workout from history', (
    tester,
  ) async {
    final server = TestApi();
    Json? workout;
    server.respond('GET', '/exercises', [
      {'id': 7, 'name': 'Приседания', 'muscleGroup': 'LEGS'},
      {'id': 8, 'name': 'Жим лёжа', 'muscleGroup': 'CHEST'},
    ]);
    server.respondWith(
      'GET',
      '/workouts',
      (_) => (200, workout == null ? [] : [workout]),
    );
    server.respondWith('POST', '/workouts', (request) {
      workout = {
        'id': 1,
        'performedAt': request.data['performedAt'],
        'entries': [
          {'exerciseName': 'Приседания', 'sets': 4, 'reps': 8, 'weightKg': 25},
        ],
      };
      return (201, workout);
    });
    server.respondWith('GET', '/workouts/1', (_) => (200, workout));
    server.respondWith('DELETE', '/workouts/1', (_) {
      workout = null;
      return (204, null);
    });
    await openApp(tester, server, signedIn: true);

    await tapText(tester, 'Тренировки');
    await tapText(tester, 'Новая тренировка');
    await tapText(tester, 'Добавить упражнение');
    await tapText(tester, 'Ноги');
    expect(find.text('Жим лёжа'), findsNothing);
    await tapText(tester, 'Приседания');
    await enter(tester, 'Подходы', '4');
    await enter(tester, 'Повторения', '8');
    await enter(tester, 'Рабочий вес, кг', '25');
    await tapText(tester, 'Добавить');
    await tapText(tester, 'Сохранить тренировку');
    expect(server.lastRequest('POST', '/workouts').data['entries'], [
      {'exerciseId': 7, 'sets': 4, 'reps': 8, 'weightKg': 25},
    ]);
    server.respond('GET', '/dashboard', dashboard(workouts: [workout!]));
    await tapText(tester, 'Главная');
    await tapText(tester, 'Приседания');
    expect(find.text('История'), findsOneWidget);
    await tapText(tester, 'Приседания');
    expect(find.text('4 × 8 · 25 кг'), findsOneWidget);
    await tapText(tester, 'Удалить тренировку');
    await tapText(tester, 'Удалить');
    expect(find.text('Тренировок пока нет'), findsOneWidget);
  });

  testWidgets('opens both administration catalogs with an admin account', (
    tester,
  ) async {
    final server = TestApi(role: 'ADMIN');
    server.respond('GET', '/admin/foods', []);
    server.respond('GET', '/admin/exercises', []);
    await openApp(tester, server, signedIn: true);

    await tapText(tester, 'Профиль');
    await tapText(tester, 'Управление справочниками');
    await tapText(tester, 'Продукты');
    expect(find.text('Каталог продуктов'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Упражнения');
    expect(find.text('Библиотека упражнений'), findsOneWidget);
    expect(
      server.lastRequest('GET', '/admin/foods').headers['Authorization'],
      'Bearer test-token',
    );
    expect(
      server.lastRequest('GET', '/admin/exercises').headers['Authorization'],
      'Bearer test-token',
    );
  });
}

Future<void> openApp(
  WidgetTester tester,
  TestApi server, {
  bool signedIn = false,
  bool resetStorage = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(440, 1100);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  if (resetStorage) {
    FlutterSecureStorage.setMockInitialValues({
      if (signedIn) 'fittrack_session': 'test-token',
    });
  }
  final session = SessionController(server.api)..restore();
  addTearDown(session.dispose);
  await tester.pumpWidget(FitTrackApp(session: session));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String label) async {
  final finder = find.text(label).last;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String label, String value) async {
  final field = find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}
