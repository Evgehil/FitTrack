import 'package:flutter/material.dart';

import '../services/api.dart';
import '../models/nutrition.dart';

String amount(double value) =>
    (value == value.roundToDouble()
            ? value.toStringAsFixed(0)
            : value.toStringAsFixed(1))
        .replaceFirst('.', ',');

String compactDate(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatCompactDate(date);

String workoutTime(BuildContext context, DateTime date) =>
    '${compactDate(context, date)}, ${TimeOfDay.fromDateTime(date).format(context)}';

Future<DateTime?> chooseDate(BuildContext context, DateTime initial) =>
    showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(initial.year < 1900 ? initial.year : 1900),
      lastDate: DateTime(initial.year > 2100 ? initial.year : 2100, 12, 31),
    );

String errorMessage(Object error) => error is ApiException
    ? error.message
    : 'Не удалось выполнить действие. Повторите попытку.';

void notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

double? decimal(String value) =>
    double.tryParse(value.trim().replaceAll(',', '.'));

String decimalInput(double? value) =>
    value
        ?.toString()
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceFirst('.', ',') ??
    '';

String? numberError(String? value, num min, num max, {bool integer = false}) {
  final input = value ?? '';
  final number = integer ? int.tryParse(input.trim()) : decimal(input);
  if (number == null || !number.isFinite || number < min || number > max) {
    return 'Введите число от $min до $max';
  }
  return null;
}

class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    required this.min,
    required this.max,
    this.integer = false,
    this.optional = false,
  });

  final TextEditingController controller;
  final String label;
  final num min;
  final num max;
  final bool integer;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.numberWithOptions(decimal: !integer),
      validator: (value) {
        if (optional && (value == null || value.trim().isEmpty)) return null;
        return numberError(value, min, max, integer: integer);
      },
    );
  }
}

class ChoiceField<T> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.value,
    required this.values,
    required this.text,
    required this.onChanged,
    this.optional = false,
  });

  final String label;
  final T? value;
  final List<T> values;
  final String Function(T) text;
  final ValueChanged<T?> onChanged;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        if (optional) DropdownMenuItem<T>(child: const Text('Не выбрано')),
        for (final item in values)
          DropdownMenuItem<T>(value: item, child: Text(text(item))),
      ],
      onChanged: onChanged,
      validator: (item) =>
          item == null && !optional ? 'Выберите значение' : null,
    );
  }
}

class ContentList extends StatelessWidget {
  const ContentList(this.children, {super.key, this.onRefresh});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: children.length,
      itemBuilder: (_, index) => children[index],
      separatorBuilder: (_, _) => const SizedBox(height: 12),
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

class FormList extends StatelessWidget {
  const FormList(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: children,
    ),
  );
}

class LoadView<T> extends StatelessWidget {
  const LoadView({
    super.key,
    required this.future,
    required this.retry,
    required this.builder,
  });

  final Future<T> future;
  final VoidCallback retry;
  final Widget Function(T) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return RetryView(
            message: errorMessage(snapshot.error!),
            onRetry: retry,
          );
        }
        return builder(snapshot.requireData);
      },
    );
  }
}

class RetryView extends StatelessWidget {
  const RetryView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.titleLarge);
}

class MacrosRow extends StatelessWidget {
  const MacrosRow(this.values, {super.key});

  final Macros values;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _Macro('Ккал', values.calories),
      _Macro('Белки', values.protein, grams: true),
      _Macro('Жиры', values.fat, grams: true),
      _Macro('Углеводы', values.carbs, grams: true),
    ],
  );
}

class _Macro extends StatelessWidget {
  const _Macro(this.label, this.value, {this.grams = false});

  final String label;
  final double value;
  final bool grams;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '${amount(value)}${grams ? ' г' : ''}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

Future<bool> confirmDelete(BuildContext context, String title) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Удалить'),
            ),
          ],
        ),
      ) ??
      false;
}
