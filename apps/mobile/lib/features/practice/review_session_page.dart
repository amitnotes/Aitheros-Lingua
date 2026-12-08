import 'package:flutter/material.dart';

import '../../app.dart';
import '../../app_service.dart';
import '../../core/scheduler.dart';
import '../../theme.dart';

/// S08 Flashcards (FR-06). Due items first, then new items. One event per rating.
class ReviewSessionPage extends StatefulWidget {
  const ReviewSessionPage({super.key});

  @override
  State<ReviewSessionPage> createState() => _ReviewSessionPageState();
}

class _ReviewSessionPageState extends State<ReviewSessionPage> {
  List<String>? _queue;
  int _index = 0;
  bool _revealed = false;
  bool _rating = false;
  int _rated = 0;

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final s = AppScope.of(context);
    final due = await s.dueQueue();
    final fresh = await s.newItemQueue();
    if (!mounted) return;
    setState(() => _queue = [...due, ...fresh]);
  }

  Future<void> _rate(Rating rating) async {
    final s = AppScope.of(context);
    final id = _queue![_index];
    setState(() => _rating = true);
    await s.rate(id, rating);
    if (!mounted) return;
    setState(() {
      _rated++;
      _index++;
      _revealed = false;
      _rating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final queue = _queue;
    return Scaffold(
      appBar: AppBar(title: const Text('Flashcards')),
      body: queue == null
          ? const Center(child: CircularProgressIndicator())
          : queue.isEmpty
              ? const _Results(message: 'Nothing is due and no new items are queued. Learn more words to start.')
              : _index >= queue.length
                  ? _Results(message: 'Session complete. You rated $_rated card(s). Due items return on schedule.')
                  : _card(s, queue[_index]),
    );
  }

  Widget _card(AppService s, String id) {
    final lemma = s.pack.lemmaById(id);
    final sentence = s.pack.sentenceById(id);
    final front = lemma != null ? '${lemma.article == null ? '' : '${lemma.article} '}${lemma.lemma}' : sentence!.target;
    final back = lemma != null ? '${lemma.gloss} · ${lemma.ipa}' : sentence!.gloss;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text('${_index + 1} of ${_queue!.length}'),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(front, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Brand.indigo)),
                      const SizedBox(height: 16),
                      if (_revealed) Text(back, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!_revealed)
            FilledButton(
              onPressed: () async {
                await s.learn(id);
                if (!mounted) return;
                setState(() => _revealed = true);
              },
              child: const Text('Reveal answer'),
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final r in Rating.values)
                  OutlinedButton(
                    onPressed: _rating ? null : () => _rate(r),
                    child: Text(_label(r)),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  String _label(Rating r) => switch (r) {
        Rating.again => 'Again',
        Rating.hard => 'Hard',
        Rating.good => 'Good',
        Rating.easy => 'Easy',
      };
}

class _Results extends StatelessWidget {
  const _Results({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
}
