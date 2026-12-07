import 'package:flutter/material.dart';

import '../services/api.dart';
import '../models/catalog.dart';
import '../widgets/common_widgets.dart';

enum CatalogMode { browse, pick, admin }

class FoodCatalogScreen extends StatefulWidget {
  const FoodCatalogScreen({
    super.key,
    required this.api,
    this.mode = CatalogMode.browse,
  });

  final FitTrackApi api;
  final CatalogMode mode;

  @override
  State<FoodCatalogScreen> createState() => _FoodCatalogState();
}

class _FoodCatalogState extends State<FoodCatalogScreen> {
  bool get _admin => widget.mode == CatalogMode.admin;
  bool get _pick => widget.mode == CatalogMode.pick;
  late Future<List<Product>> _products = widget.api.foods(admin: _admin);
  String _search = '';

  void _reload() {
    final products = widget.api.foods(admin: _admin);
    setState(() {
      _products = products;
    });
  }

  Future<void> _edit([Product? product]) async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<Product>(
        builder: (_) =>
            _FoodEditor(api: widget.api, admin: _admin, product: product),
      ),
    );
    if (!mounted || saved == null) return;
    if (_pick) {
      Navigator.pop(context, saved);
    } else {
      _reload();
    }
  }

  Future<void> _delete(Product product) async {
    final confirmed = await confirmDelete(
      context,
      'Удалить «${product.name}»?',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.api.deleteFood(product.id);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_pick ? 'Добавить продукт' : 'Каталог продуктов'),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (value) =>
                setState(() => _search = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              labelText: 'Поиск по названию',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: LoadView<List<Product>>(
            future: _products,
            retry: _reload,
            builder: (products) {
              final matches = products
                  .where(
                    (product) => product.name.toLowerCase().contains(_search),
                  )
                  .toList();
              if (matches.isEmpty) {
                return const Center(child: Text('Продукты не найдены'));
              }
              return ContentList([
                for (final product in matches)
                  Card(
                    child: ListTile(
                      title: Text(product.name),
                      subtitle: Text(
                        '${amount(product.per100g.calories)} ккал на 100 г'
                        '${product.personal ? ' · свой продукт' : ''}',
                      ),
                      onTap: _pick
                          ? () => Navigator.pop(context, product)
                          : _admin
                          ? () => _edit(product)
                          : () => _details(product),
                      trailing: _admin
                          ? IconButton(
                              onPressed: () => _delete(product),
                              tooltip: 'Удалить продукт',
                              icon: const Icon(Icons.delete_outline),
                            )
                          : _pick
                          ? const Icon(Icons.add_circle_outline)
                          : null,
                    ),
                  ),
              ]);
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: _edit,
              icon: const Icon(Icons.add),
              label: Text(_admin ? 'Добавить продукт' : 'Создать свой продукт'),
            ),
          ),
        ),
      ],
    ),
  );

  void _details(Product product) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(product.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('На 100 г'),
            const SizedBox(height: 12),
            MacrosRow(product.per100g),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
}

class _FoodEditor extends StatefulWidget {
  const _FoodEditor({required this.api, required this.admin, this.product});

  final FitTrackApi api;
  final bool admin;
  final Product? product;

  @override
  State<_FoodEditor> createState() => _FoodEditorState();
}

class _FoodEditorState extends State<_FoodEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _calories = _number(widget.product?.per100g.calories);
  late final _protein = _number(widget.product?.per100g.protein);
  late final _fat = _number(widget.product?.per100g.fat);
  late final _carbs = _number(widget.product?.per100g.carbs);
  bool _busy = false;

  TextEditingController _number(double? value) =>
      TextEditingController(text: decimalInput(value));

  @override
  void dispose() {
    for (final controller in [_name, _calories, _protein, _fat, _carbs]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final saved = await widget.api.saveFood(
        {
          'name': _name.text.trim(),
          'calories': decimal(_calories.text),
          'protein': decimal(_protein.text),
          'fat': decimal(_fat.text),
          'carbs': decimal(_carbs.text),
        },
        admin: widget.admin,
        id: widget.product?.id,
      );
      if (mounted) Navigator.pop(context, saved);
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.product == null ? 'Новый продукт' : 'Редактировать продукт',
      ),
    ),
    body: Form(
      key: _form,
      child: FormList([
        TextFormField(
          controller: _name,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Название'),
          validator: (value) =>
              value!.trim().isEmpty ? 'Введите название' : null,
        ),
        const SectionTitle('На 100 г'),
        NumberField(
          controller: _calories,
          label: 'Калории, ккал',
          min: 0,
          max: 900,
        ),
        NumberField(controller: _protein, label: 'Белки, г', min: 0, max: 100),
        NumberField(controller: _fat, label: 'Жиры, г', min: 0, max: 100),
        NumberField(controller: _carbs, label: 'Углеводы, г', min: 0, max: 100),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Сохранить продукт'),
        ),
      ]),
    ),
  );
}

class ExerciseCatalogScreen extends StatefulWidget {
  const ExerciseCatalogScreen({
    super.key,
    required this.api,
    this.mode = CatalogMode.browse,
  });

  final FitTrackApi api;
  final CatalogMode mode;

  @override
  State<ExerciseCatalogScreen> createState() => _ExerciseCatalogState();
}

class _ExerciseCatalogState extends State<ExerciseCatalogScreen> {
  bool get _admin => widget.mode == CatalogMode.admin;
  bool get _pick => widget.mode == CatalogMode.pick;
  late Future<List<Exercise>> _exercises = widget.api.exercises(admin: _admin);
  MuscleGroup? _group;

  void _reload() {
    final exercises = widget.api.exercises(admin: _admin);
    setState(() {
      _exercises = exercises;
    });
  }

  Future<void> _edit([Exercise? exercise]) async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => _ExerciseEditor(api: widget.api, exercise: exercise),
      ),
    );
    if (mounted && saved == true) _reload();
  }

  Future<void> _delete(Exercise exercise) async {
    final confirmed = await confirmDelete(
      context,
      'Удалить «${exercise.name}»?',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.api.deleteExercise(exercise.id);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_pick ? 'Выбор упражнения' : 'Библиотека упражнений'),
    ),
    body: Column(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Все'),
                selected: _group == null,
                onSelected: (_) => setState(() => _group = null),
              ),
              for (final group in MuscleGroup.values)
                ChoiceChip(
                  label: Text(group.label),
                  selected: _group == group,
                  onSelected: (_) => setState(() => _group = group),
                ),
            ],
          ),
        ),
        Expanded(
          child: LoadView<List<Exercise>>(
            future: _exercises,
            retry: _reload,
            builder: (exercises) {
              final matches = exercises
                  .where(
                    (exercise) =>
                        _group == null || exercise.muscleGroup == _group,
                  )
                  .toList();
              if (matches.isEmpty) {
                return const Center(child: Text('Упражнения не найдены'));
              }
              return ContentList([
                for (final exercise in matches)
                  Card(
                    child: ListTile(
                      title: Text(exercise.name),
                      subtitle: Text(exercise.muscleGroup.label),
                      onTap: _pick
                          ? () => Navigator.pop(context, exercise)
                          : _admin
                          ? () => _edit(exercise)
                          : null,
                      trailing: _admin
                          ? IconButton(
                              onPressed: () => _delete(exercise),
                              tooltip: 'Удалить упражнение',
                              icon: const Icon(Icons.delete_outline),
                            )
                          : _pick
                          ? const Icon(Icons.add_circle_outline)
                          : null,
                    ),
                  ),
              ]);
            },
          ),
        ),
        if (_admin)
          SafeArea(
            top: false,
            child: FilledButton.icon(
              onPressed: _edit,
              icon: const Icon(Icons.add),
              label: const Text('Добавить упражнение'),
            ),
          ),
      ],
    ),
  );
}

class _ExerciseEditor extends StatefulWidget {
  const _ExerciseEditor({required this.api, this.exercise});

  final FitTrackApi api;
  final Exercise? exercise;

  @override
  State<_ExerciseEditor> createState() => _ExerciseEditorState();
}

class _ExerciseEditorState extends State<_ExerciseEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.exercise?.name);
  late MuscleGroup? _group = widget.exercise?.muscleGroup;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.api.saveExercise({
        'name': _name.text.trim(),
        'muscleGroup': _group!.code,
      }, id: widget.exercise?.id);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.exercise == null
            ? 'Новое упражнение'
            : 'Редактировать упражнение',
      ),
    ),
    body: Form(
      key: _form,
      child: FormList([
        TextFormField(
          controller: _name,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Название'),
          validator: (value) =>
              value!.trim().isEmpty ? 'Введите название' : null,
        ),
        ChoiceField(
          label: 'Группа мышц',
          value: _group,
          values: MuscleGroup.values,
          text: (value) => value.label,
          onChanged: (value) => _group = value,
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Сохранить упражнение'),
        ),
      ]),
    ),
  );
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.api});

  final FitTrackApi api;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Управление справочниками')),
    body: ContentList([
      Card(
        child: ListTile(
          leading: const Icon(Icons.restaurant_menu),
          title: const Text('Продукты'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  FoodCatalogScreen(api: api, mode: CatalogMode.admin),
            ),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.fitness_center),
          title: const Text('Упражнения'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  ExerciseCatalogScreen(api: api, mode: CatalogMode.admin),
            ),
          ),
        ),
      ),
    ]),
  );
}
