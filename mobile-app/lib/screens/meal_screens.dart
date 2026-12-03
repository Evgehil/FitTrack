import 'package:flutter/material.dart';

import '../services/api.dart';
import 'catalog_screens.dart';
import '../models/catalog.dart';
import '../models/meal.dart';
import '../widgets/common_widgets.dart';

class MealsScreen extends StatefulWidget {
  const MealsScreen({super.key, required this.api});

  final FitTrackApi api;

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  DateTime _date = DateTime.now();
  late Future<MealDay> _day = widget.api.meals(_date);

  void _reload() {
    final day = widget.api.meals(_date);
    setState(() {
      _day = day;
    });
  }

  void _setDate(DateTime date) {
    _date = date;
    _reload();
  }

  Future<void> _selectDate() async {
    final date = await chooseDate(context, _date);
    if (mounted && date != null) _setDate(date);
  }

  Future<void> _addMeal() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => _MealEditor(api: widget.api, date: _date),
      ),
    );
    if (mounted && result == true) _reload();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () =>
                  _setDate(DateTime(_date.year, _date.month, _date.day - 1)),
              tooltip: 'Предыдущий день',
              icon: const Icon(Icons.chevron_left),
            ),
            TextButton.icon(
              onPressed: _selectDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(compactDate(context, _date)),
            ),
            IconButton(
              onPressed: () =>
                  _setDate(DateTime(_date.year, _date.month, _date.day + 1)),
              tooltip: 'Следующий день',
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          FilledButton.icon(
            onPressed: _addMeal,
            icon: const Icon(Icons.add),
            label: const Text('Приём пищи'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FoodCatalogScreen(api: widget.api),
              ),
            ),
            child: const Text('Каталог продуктов'),
          ),
        ],
      ),
      Expanded(
        child: LoadView<MealDay>(
          future: _day,
          retry: _reload,
          builder: (day) => ContentList([
            const SectionTitle('Итого за день'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: MacrosRow(day.total),
              ),
            ),
            if (day.meals.isEmpty)
              const ListTile(title: Text('За этот день записей пока нет')),
            for (final meal in day.meals) _MealCard(meal),
          ]),
        ),
      ),
    ],
  );
}

class _MealCard extends StatelessWidget {
  const _MealCard(this.meal);

  final Meal meal;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      title: Text(meal.kind.label),
      subtitle: Text('${amount(meal.total.calories)} ккал'),
      initiallyExpanded: true,
      children: [
        for (final item in meal.items)
          ListTile(
            dense: true,
            title: Text(item.name),
            subtitle: Text('${amount(item.grams)} г'),
            trailing: Text('${amount(item.nutrition.calories)} ккал'),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
          child: MacrosRow(meal.total),
        ),
      ],
    ),
  );
}

class _MealEditor extends StatefulWidget {
  const _MealEditor({required this.api, required this.date});

  final FitTrackApi api;
  final DateTime date;

  @override
  State<_MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends State<_MealEditor> {
  MealKind _kind = MealKind.breakfast;
  final List<PortionDraft> _items = [];
  bool _busy = false;

  Future<void> _addItem() async {
    final product = await Navigator.of(context).push(
      MaterialPageRoute<Product>(
        builder: (_) =>
            FoodCatalogScreen(api: widget.api, mode: CatalogMode.pick),
      ),
    );
    if (!mounted || product == null) return;
    final grams = await showDialog<double>(
      context: context,
      builder: (_) => _PortionDialog(product: product),
    );
    if (mounted && grams != null) {
      setState(() => _items.add(PortionDraft(product, grams)));
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await widget.api.addMeal(widget.date, _kind, _items);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Новый приём пищи')),
    body: FormList([
      Text(compactDate(context, widget.date)),
      ChoiceField(
        label: 'Тип приёма',
        value: _kind,
        values: MealKind.values,
        text: (value) => value.label,
        onChanged: (value) {
          if (value != null) _kind = value;
        },
      ),
      for (final (index, item) in _items.indexed)
        Card(
          child: ListTile(
            title: Text(item.product.name),
            subtitle: Text('${amount(item.grams)} г'),
            trailing: IconButton(
              tooltip: 'Убрать продукт',
              onPressed: _busy
                  ? null
                  : () => setState(() => _items.removeAt(index)),
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      OutlinedButton.icon(
        onPressed: _busy || _items.length >= 50 ? null : _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Добавить продукт'),
      ),
      FilledButton(
        onPressed: _busy || _items.isEmpty ? null : _save,
        child: const Text('Сохранить приём пищи'),
      ),
    ]),
  );
}

class _PortionDialog extends StatefulWidget {
  const _PortionDialog({required this.product});

  final Product product;

  @override
  State<_PortionDialog> createState() => _PortionDialogState();
}

class _PortionDialogState extends State<_PortionDialog> {
  final _form = GlobalKey<FormState>();
  final _grams = TextEditingController(text: '100');

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product.name),
    content: Form(
      key: _form,
      child: NumberField(
        controller: _grams,
        label: 'Вес порции, г',
        min: 1,
        max: 10000,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Отмена'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, decimal(_grams.text));
          }
        },
        child: const Text('Добавить'),
      ),
    ],
  );
}
