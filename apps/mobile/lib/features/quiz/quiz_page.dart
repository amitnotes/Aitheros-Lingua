import 'package:flutter/material.dart';

import '../../app.dart';
import '../../data/content_pack.dart';

/// S09 Quiz (FR-07): MCQ by option ID, cloze by normalised text. Each check is stored once.
class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _index = 0;
  String? _response;
  bool? _correct;
  int _score = 0;
  int _answered = 0;

  Future<void> _check(Exercise e) async {
    final response = _response;
    if (response == null || response.trim().isEmpty) return;
    final correct = await AppScope.of(context).checkExercise(e, response);
    if (!mounted) return;
    setState(() {
      _correct = correct;
      _answered++;
      if (correct) _score++;
    });
  }

  void _next() {
    setState(() {
      _index++;
      _response = null;
      _correct = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final exercises = AppScope.of(context).pack.exercises;
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz')),
      body: _index >= exercises.length
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Results: $_score of $_answered correct. These are demo results from the sample pack, not a certification.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _body(exercises[_index]),
    );
  }

  Widget _body(Exercise e) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('${_index + 1} of ${AppScope.of(context).pack.exercises.length}'),
        const SizedBox(height: 8),
        Text(e.prompt, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (e is McqExercise)
          for (final o in e.options)
            RadioListTile<String>(
              value: o.id,
              groupValue: _response,
              title: Text(o.text),
              onChanged: _correct != null ? null : (v) => setState(() => _response = v),
            )
        else if (e is ClozeExercise)
          TextField(
            enabled: _correct == null,
            decoration: const InputDecoration(labelText: 'Your answer', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => _response = v),
          ),
        const SizedBox(height: 12),
        if (_correct == null)
          FilledButton(onPressed: () => _check(e), child: const Text('Check'))
        else ...[
          Text(
            _correct! ? 'Correct.' : 'Not quite.',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(e.explanation),
          const SizedBox(height: 8),
          FilledButton(onPressed: _next, child: const Text('Next')),
        ],
      ],
    );
  }
}
