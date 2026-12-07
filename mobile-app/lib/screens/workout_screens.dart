import 'package:flutter/material.dart';

import '../services/api.dart';
import 'catalog_screens.dart';
import '../models/catalog.dart';
import '../models/workout.dart';
import '../widgets/common_widgets.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key, required this.api});

  final FitTrackApi api;

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  late Future<List<Workout>> _history = widget.api.workouts();

  void _reload() {
    final history = widget.api.workouts();
    setState(() {
      _history = history;
    });
  }

  Future<void> _create() async {
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<bool>(builder: (_) => _WorkoutEditor(api: widget.api)),
    );
    if (mounted && saved == true) _reload();
  }

  Future<void> _open(Workout workout) async {
    final deleted = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => _WorkoutDetails(api: widget.api, id: workout.id),
      ),
    );
    if (mounted && deleted == true) _reload();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Новая тренировка'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ExerciseCatalogScreen(api: widget.api),
                ),
              ),
              child: const Text('Упражнения'),
            ),
          ],
        ),
      ),
      Expanded(
        child: LoadView<List<Workout>>(
          future: _history,
          retry: _reload,
          builder: (history) => ContentList([
            const SectionTitle('История'),
            if (history.isEmpty)
              const ListTile(title: Text('Тренировок пока нет')),
            for (final workout in history)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.fitness_center),
                  title: Text(workoutTime(context, workout.performedAt)),
                  subtitle: Text(
                    workout.entries.map((entry) => entry.name).join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(workout),
                ),
              ),
          ]),
        ),
      ),
    ],
  );
}

class _WorkoutEditor extends StatefulWidget {
  const _WorkoutEditor({required this.api});

  final FitTrackApi api;

  @override
  State<_WorkoutEditor> createState() => _WorkoutEditorState();
}

class _WorkoutEditorState extends State<_WorkoutEditor> {
  DateTime _date = DateTime.now();
  final List<ExerciseDraft> _entries = [];
  bool _busy = false;

  Future<void> _selectDate() async {
    final selected = await chooseDate(context, _date);
    if (!mounted || selected == null) return;
    setState(
      () => _date = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _date.hour,
        _date.minute,
      ),
    );
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (!mounted || time == null) return;
    setState(
      () => _date = DateTime(
        _date.year,
        _date.month,
        _date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _addExercise() async {
    final exercise = await Navigator.of(context).push(
      MaterialPageRoute<Exercise>(
        builder: (_) =>
            ExerciseCatalogScreen(api: widget.api, mode: CatalogMode.pick),
      ),
    );
    if (!mounted || exercise == null) return;
    final entry = await showDialog<ExerciseDraft>(
      context: context,
      builder: (_) => _ExerciseEntryDialog(exercise: exercise),
    );
    if (mounted && entry != null) setState(() => _entries.add(entry));
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await widget.api.addWorkout(_date, _entries);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Новая тренировка')),
    body: FormList([
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _busy ? null : _selectDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(compactDate(context, _date)),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _selectTime,
            icon: const Icon(Icons.schedule),
            label: Text(TimeOfDay.fromDateTime(_date).format(context)),
          ),
        ],
      ),
      for (final (index, entry) in _entries.indexed)
        Card(
          child: ListTile(
            title: Text(entry.exercise.name),
            subtitle: Text(
              _entryDetails(entry.sets, entry.reps, entry.weightKg),
            ),
            trailing: IconButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _entries.removeAt(index)),
              tooltip: 'Убрать упражнение',
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      OutlinedButton.icon(
        onPressed: _busy || _entries.length >= 50 ? null : _addExercise,
        icon: const Icon(Icons.add),
        label: const Text('Добавить упражнение'),
      ),
      FilledButton(
        onPressed: _busy || _entries.isEmpty ? null : _save,
        child: const Text('Сохранить тренировку'),
      ),
    ]),
  );
}

class _ExerciseEntryDialog extends StatefulWidget {
  const _ExerciseEntryDialog({required this.exercise});

  final Exercise exercise;

  @override
  State<_ExerciseEntryDialog> createState() => _ExerciseEntryDialogState();
}

class _ExerciseEntryDialogState extends State<_ExerciseEntryDialog> {
  final _form = GlobalKey<FormState>();
  final _sets = TextEditingController(text: '3');
  final _reps = TextEditingController(text: '10');
  final _weight = TextEditingController(text: '0');

  @override
  void dispose() {
    _sets.dispose();
    _reps.dispose();
    _weight.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      ExerciseDraft(
        widget.exercise,
        int.parse(_sets.text.trim()),
        int.parse(_reps.text.trim()),
        decimal(_weight.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.exercise.name),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          NumberField(
            controller: _sets,
            label: 'Подходы',
            min: 1,
            max: 100,
            integer: true,
          ),
          NumberField(
            controller: _reps,
            label: 'Повторения',
            min: 1,
            max: 1000,
            integer: true,
          ),
          NumberField(
            controller: _weight,
            label: 'Рабочий вес, кг',
            min: 0,
            max: 1000,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Отмена'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Добавить')),
    ],
  );
}

class _WorkoutDetails extends StatefulWidget {
  const _WorkoutDetails({required this.api, required this.id});

  final FitTrackApi api;
  final int id;

  @override
  State<_WorkoutDetails> createState() => _WorkoutDetailsState();
}

class _WorkoutDetailsState extends State<_WorkoutDetails> {
  late Future<Workout> _workout = widget.api.workout(widget.id);
  bool _deleting = false;

  void _reload() {
    final workout = widget.api.workout(widget.id);
    setState(() {
      _workout = workout;
    });
  }

  Future<void> _delete() async {
    final confirmed = await confirmDelete(context, 'Удалить тренировку?');
    if (!mounted || !confirmed) return;
    setState(() => _deleting = true);
    try {
      await widget.api.deleteWorkout(widget.id);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Тренировка')),
    body: LoadView<Workout>(
      future: _workout,
      retry: _reload,
      builder: (workout) => ContentList([
        SectionTitle(workoutTime(context, workout.performedAt)),
        for (final entry in workout.entries)
          Card(
            child: ListTile(
              title: Text(entry.name),
              subtitle: Text(
                _entryDetails(entry.sets, entry.reps, entry.weightKg),
              ),
            ),
          ),
        TextButton.icon(
          onPressed: _deleting ? null : _delete,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Удалить тренировку'),
        ),
      ]),
    ),
  );
}

String _entryDetails(int sets, int reps, double weight) =>
    '$sets × $reps · ${amount(weight)} кг';
